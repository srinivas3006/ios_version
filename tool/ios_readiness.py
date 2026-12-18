"""Validate local iOS setup; optionally prepare/check Universal Links hosting.

No Apple credentials are needed for local checks. This does not compile Swift.
"""
import argparse
import json
import plistlib
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUNDLE = "com.vaaradhi.vaaradhi"
HOSTS = ("vaaradhinews.com", "www.vaaradhinews.com")
ROUTES = {f"/{name}/*" for name in ("article", "poster", "poll", "ugc", "video", "short")}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def validate_signing(project, debug):
    blocks = re.findall(r"isa = XCBuildConfiguration;([^{}]+?)buildSettings = \{(.*?)\};\s*name = (\w+);",
                        project, re.S)
    seen = []
    for _, settings, name in blocks:
        if "INFOPLIST_FILE = Runner/Info.plist;" not in settings:
            continue
        seen.append(name)
        check(f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};" in settings, f"Wrong Runner ID in {name}")
        value = '"$(VAARADHI_DEBUG_ENTITLEMENTS)"' if name == "Debug" else "Runner/Runner.entitlements"
        check(f"CODE_SIGN_ENTITLEMENTS = {value};" in settings, f"Wrong entitlements in {name}")
    check(sorted(seen) == ["Debug", "Profile", "Release"], "Expected three Runner configurations")
    check("VAARADHI_DEBUG_ENTITLEMENTS = Runner/Runner.entitlements" in debug,
          "Debug must default to full entitlements")


def validate_local():
    with (ROOT / "ios/Runner/Info.plist").open("rb") as file:
        info = plistlib.load(file)
    for key in ("NSCameraUsageDescription", "NSMicrophoneUsageDescription",
                "NSPhotoLibraryUsageDescription", "NSPhotoLibraryAddUsageDescription",
                "NSLocationWhenInUseUsageDescription"):
        check(bool(info.get(key, "").strip()), f"Missing purpose string: {key}")
    check(info.get("FlutterDeepLinkingEnabled") is False, "Duplicate Flutter link routing is enabled")
    schemes = {scheme for item in info.get("CFBundleURLTypes", [])
               for scheme in item.get("CFBundleURLSchemes", [])}
    for scheme in ("varadhi", "vaaradhi"):
        check(scheme in schemes, f"Missing {scheme} custom scheme")
    with (ROOT / "ios/Runner/GoogleService-Info.plist").open("rb") as file:
        firebase = plistlib.load(file)
    check(firebase["BUNDLE_ID"] == BUNDLE, "Firebase bundle ID differs from Runner")
    android = json.loads((ROOT / "android/app/google-services.json").read_text(encoding="utf-8"))
    for ios_key, android_key in (("PROJECT_ID", "project_id"), ("GCM_SENDER_ID", "project_number"),
                                 ("STORAGE_BUCKET", "storage_bucket")):
        check(firebase.get(ios_key) and firebase[ios_key] == android["project_info"][android_key],
              f"Firebase project mismatch: {ios_key}")
    check(firebase.get("API_KEY") and firebase["GOOGLE_APP_ID"].startswith(
        f"1:{firebase['GCM_SENDER_ID']}:ios:"), "Missing Firebase API key or invalid iOS App ID")
    callback = "app-" + firebase["GOOGLE_APP_ID"].replace(":", "-")
    check(callback in schemes, "Firebase Phone Auth callback scheme is missing")
    with (ROOT / "ios/Runner/Runner.entitlements").open("rb") as file:
        entitlements = plistlib.load(file)
    check({f"applinks:{host}" for host in HOSTS}.issubset(
        entitlements.get("com.apple.developer.associated-domains", [])), "Missing associated domains")
    check(entitlements.get("aps-environment") in ("development", "production"), "Missing APNs entitlement")
    check(bool(entitlements.get("keychain-access-groups")), "Missing Keychain access group")
    project = (ROOT / "ios/Runner.xcodeproj/project.pbxproj").read_text(encoding="utf-8")
    targets = re.findall(r"IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);", project)
    check(len(targets) >= 3 and all(float(t) >= 15 for t in targets), "Every deployment target must be iOS 15+")
    validate_signing(project, (ROOT / "ios/Flutter/Debug.xcconfig").read_text(encoding="utf-8"))
    for resource in ("GoogleService-Info.plist", "PrivacyInfo.xcprivacy"):
        check(project.count(f"{resource} in Resources") == 2, f"Missing Runner resource: {resource}")
    privacy = plistlib.loads((ROOT / "ios/Runner/PrivacyInfo.xcprivacy").read_bytes())
    check(any(item["NSPrivacyAccessedAPIType"] == "NSPrivacyAccessedAPICategoryUserDefaults"
              and "CA92.1" in item["NSPrivacyAccessedAPITypeReasons"]
              for item in privacy["NSPrivacyAccessedAPITypes"]), "Missing app preferences reason")
    check("VideoWatermarkBridge.swift in Sources" in project, "Video bridge is not compiled by Runner")
    aasa = json.loads((ROOT / "docs/ios/apple-app-site-association").read_text(encoding="utf-8"))
    details = aasa["applinks"]["details"]
    check(any(ROUTES.issubset({c.get("/") for c in d.get("components", [])})
              for d in details), "AASA template omits a shareable content route")
    print("PASS: iOS deployment, permissions, Firebase callback, entitlements, and AASA routes")
    return aasa


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def check_live(prefix):
    failures = []
    opener = urllib.request.build_opener(NoRedirect())
    for host in HOSTS:
        url = f"https://{host}/.well-known/apple-app-site-association"
        try:
            with opener.open(url, timeout=20) as response:
                check(response.status == 200, f"HTTP {response.status}")
                check(response.headers.get_content_type() == "application/json", "Expected application/json")
                body = response.read(128 * 1024 + 1)
                check(len(body) <= 128 * 1024, "AASA exceeds 128 KB")
                details = json.loads(body)["applinks"]["details"]
                identifiers = {app for detail in details for app in
                               detail.get("appIDs", [detail.get("appID", "")])}
                check(any(re.fullmatch(r"[A-Z0-9]{10}\." + re.escape(BUNDLE), app)
                          for app in identifiers), "Missing valid Runner application identifier")
                if prefix:
                    check(f"{prefix}.{BUNDLE}" in identifiers, "Signed application identifier does not match")
                matching = [d for d in details if any(
                    app == f"{prefix}.{BUNDLE}" if prefix else
                    bool(re.fullmatch(r"[A-Z0-9]{10}\." + re.escape(BUNDLE), app))
                    for app in d.get("appIDs", [d.get("appID", "")]))]
                check(any(ROUTES.issubset({c.get("/") for c in d.get("components", [])})
                          or ROUTES.issubset(set(d.get("paths", []))) for d in matching),
                      "Runner association is missing expected content routes")
            print(f"PASS: {url}")
        except (ValueError, KeyError, TypeError, OSError, urllib.error.URLError) as error:
            failures.append(f"{url}: {error}")
    check(not failures, "\n".join(failures))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app-id-prefix", help="10-character prefix from the signed application identifier")
    parser.add_argument("--output-dir", help="Prepare host-specific .well-known files inside this repository")
    parser.add_argument("--check-live", action="store_true", help="Check both hosted AASA endpoints without redirects")
    args = parser.parse_args()
    try:
        if args.app_id_prefix:
            check(bool(re.fullmatch(r"[A-Z0-9]{10}", args.app_id_prefix)), "App ID prefix must be 10 uppercase letters/digits")
        aasa = validate_local()
        if args.output_dir:
            check(bool(args.app_id_prefix), "--output-dir requires the real --app-id-prefix")
            output = (ROOT / args.output_dir).resolve()
            check(output.is_relative_to(ROOT) and output != ROOT, "Output must be a subdirectory of this repository")
            aasa["applinks"]["details"][0]["appIDs"] = [f"{args.app_id_prefix}.{BUNDLE}"]
            for host in HOSTS:
                path = output / host / ".well-known/apple-app-site-association"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(json.dumps(aasa, indent=2) + "\n", encoding="utf-8")
                print(f"Prepared {path.relative_to(ROOT)}")
        if args.check_live:
            check_live(args.app_id_prefix)
        elif not args.output_dir:
            print("PENDING: signed app identifier and live hosting require external setup")
        return 0
    except (ValueError, KeyError, TypeError, OSError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
