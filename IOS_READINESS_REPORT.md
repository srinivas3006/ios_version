# Vaaradhi News iOS readiness

Initial audit • 17 December 2026 • main at c03b17a • Windows 11

**High — NEEDS CONFIGURATION.** Suitable for unsigned validation. Hold distribution until membership, signing, signed-device tests, privacy review and App Store checks are complete.

| Baseline before edits | Priority | Status | Evidence |
|---|---|---|---|
| Identity | High | PASS | Runner and Firebase agree on `com.vaaradhi.vaaradhi`. Preserve Play ID `com.varadhi`. |
| Build | High | REQUIRES MACOS | SwiftPM, iOS 15, Swift 5, Flutter 3.44.6. Previous Swift compiler error corrected in c03b17a. New remote test run in progress at baseline. |
| Signing | Critical | REQUIRES PAID MEMBERSHIP | No team in project. All configurations select production capabilities including push and domains, so Personal Team needs an isolated override. |
| Universal Links | High | FAIL | Both public AASA endpoints returned HTTP 200 JSON without the Runner ID. |
| Privacy | High | MISSING | No tracked Runner privacy manifest. Inspect required reasons and packaged SDK resources before submission. |
| Validation | High | REQUIRES MANUAL VERIFICATION | Windows checks started. Firebase Console, Apple account, backend records and iPhone behavior unverified. |

## 1–2. Executive summary and current status

**Critical · NEEDS CONFIGURATION** — Keep the current production identifiers and services. Continue simulator testing and limited phone development. Hold TestFlight and store submission. A static PASS below means a file, comparison or named test passed. It does not certify behavior on a device. The baseline above records the starting point before this audit's changes.

## 3–4. Configuration and identity

| Priority | Status | Source and finding |
|---|---|---|
| High | PASS | `android/app/build.gradle.kts` uses Play application ID `com.varadhi` and Kotlin namespace `com.vaaradhi.vaaradhi`. The distinction is intentional. No Android changes. |
| High | PASS | `ios/Runner.xcodeproj/project.pbxproj` sets Runner Debug, Profile and Release each to `com.vaaradhi.vaaradhi`. RunnerTests Debug, Profile and Release each use `com.vaaradhi.vaaradhi.RunnerTests`. Retain the Runner ID permanently if available to the organization's team. Check ownership before registering. |
| Medium | PASS | `ios/Runner/Info.plist` uses `$(PRODUCT_BUNDLE_IDENTIFIER)`, name and display name `Vaaradhi`, `$(FLUTTER_BUILD_NAME)` and `$(FLUTTER_BUILD_NUMBER)`. `pubspec.yaml` sets version **1.8.6**, build **25**. Verify the final archive, as CI can override these. |
| High | PASS | Existing `ios/Runner.xcworkspace` references Runner.xcodeproj. Project Debug/Profile/Release target iOS 15.0. Swift language mode 5.0. Runner uses Debug.xcconfig for Debug and Release.xcconfig for Profile/Release. Shared scheme prepares Flutter, profiles with Profile and archives with Release. FlutterSceneDelegate and implicit engine registration handle plugins and both native bridges. |
| High | PASS | `lib/core/config/app_config.dart` defaults to dev but all three cases resolve to `https://api.vaaradhinews.com` while `useRenderTestBackend=false`. Do not switch on Render for release. `ADS_MANAGED_V2` is a separate compile-time ad delivery choice. Preserve the approved production value. |

## 5. Firebase inventory

| Priority | Status | Verification |
|---|---|---|
| High | PASS | Both native files agree on project `vaaradhi-8e964`, project number / sender `730020121705` and bucket `vaaradhi-8e964.firebasestorage.app`. These are public registration identifiers. API keys and private credentials are omitted. |
| High | PASS | `android/app/google-services.json` contains Play client `com.varadhi` → `1:730020121705:android:960d3779017a1be0e626f8` and separate `com.vaaradhi.vaaradhi` → `1:730020121705:android:d4973c1dadadb21be626f8`. Gradle applies Google Services. Keep both registrations intact. |
| High | PASS | `ios/Runner/GoogleService-Info.plist` contains `com.vaaradhi.vaaradhi` → `1:730020121705:ios:6c0f54662ae211c3e626f8`, a nonempty API key, messaging enabled and the matching encoded callback in Info.plist. File reference, Runner group and Copy Bundle Resources present. Single shared file across Debug/Profile/Release. |
| Low | NOT APPLICABLE | `lib/firebase_options.dart` absent. Native default configuration is used by `Firebase.initializeApp()` in notification setup, the background handler and phone auth gateway. No Dart options file needed for this mobile setup. No direct Firebase Analytics or Crashlytics dependency. Plist analytics flag false. Custom usage and ad events still need disclosure. |
| High | REQUIRES MANUAL VERIFICATION | Console ownership, deployed key restrictions, providers, Android and iPhone initialization and token exchange need runtime checks. Verify without logging keys, tokens or phone numbers. Source files alone cannot confirm the console or delivery. |

## 6. Signing and device coverage

| Priority | Status | Scope |
|---|---|---|
| Critical | MISSING | No committed DEVELOPMENT_TEAM. RunnerTests specifies automatic signing. Runner signing must be checked with the selected team. No verified certificates, profiles, APNs key ID or App Store Connect record. Do not put private signing material in this public repository. |
| Medium | REQUIRES MACOS | Simulator and unsigned builds need Xcode and an iOS runtime. No paid account needed for layout, navigation, mock location, simulated notifications, URL schemes and native tests. Personal Team permits limited development on your own device with short-lived profiles. |
| High | REQUIRES MANUAL VERIFICATION | Use a real iPhone for camera, microphone, Photos and HEVC, location accuracy, memory pressure, audio interruptions, cold resume, Keychain persistence and end-to-end push. A simulated push does not establish APNs delivery. |
| Critical | REQUIRES PAID MEMBERSHIP | Organization App ID, push and associated domains provisioning, Apple Distribution signing, TestFlight and App Store distribution. Preserve full Keychain, APNs and associated domains entitlements. Check the signed application identifier prefix independently of the Team ID. |

See Apple's [developer account guide](https://developer.apple.com/help/account/basics/about-your-developer-account/) and [membership comparison](https://developer.apple.com/support/compare-memberships/).

## 7. Dependencies

| Priority | Status | Finding |
|---|---|---|
| Medium | PASS | Flutter stable 3.44.6 / Dart 3.12.2 match the lockfile minimum Flutter 3.44.0 / Dart 3.12.0. The pubspec's broader Dart 3.0 floor alone is insufficient. Pin the CI Flutter version on the Mac. |
| Medium | NEEDS CONFIGURATION | Outdated audit found 81 locked packages with upgrades available and 25 constrained below resolvable versions. Locked Firebase Core/Auth/Messaging 4.15.0 / 6.7.0 / 16.7.0, local notifications 22.3.1 and secure storage 10.3.1 have newer versions. Review separately with Android regression tests. No upgrade or lockfile edit here. |
| High | REQUIRES MACOS | Flutter plugin metadata lists 19 iOS entries. 17 have a Package.swift in their package trees. `flutter_tts` is native with podspecs and no detected Swift package. `path_provider_foundation` is marked non-native build. Runner links FlutterGeneratedPluginSwiftPackage. No tracked Podfile or Podfile.lock. Allow Flutter to generate CocoaPods fallback and verify TTS registration and speech on launch. Do not regenerate ios/. |

## 8–9. Permissions, privacy and security

| Priority | Status | Finding |
|---|---|---|
| Medium | PASS | Info.plist includes NSCameraUsageDescription for reporting, NSMicrophoneUsageDescription for video sound, NSPhotoLibraryUsageDescription for profile/report selection, NSPhotoLibraryAddUsageDescription for exports and NSLocationWhenInUseUsageDescription for nearby news. No separate video permission. Verify limited, denied, approximate and Settings recovery flows. |
| Medium | PASS | UIBackgroundModes contains remote-notification. Notifications use runtime authorization. No ATS arbitrary-load exception. Media URL utilities can accept HTTP. Require HTTPS on actual API, CDN, redirects and creatives. Fix any insecure origin upstream. |
| Low | NOT APPLICABLE | No feature identified requiring always-on location, background audio, Face ID, production LAN discovery or a standalone tracking prompt. TTS and playback need interruption tests. Keep debugging service discovery separate from production. |
| High | NEEDS CONFIGURATION | Added Runner privacy manifest for app preferences through shared_preferences (UserDefaults CA92.1). No direct native Runner use of boot time, disk space, file timestamps or keyboard enumeration found in the checked source. Audit Flutter/Dart transitive file and cache access in the archive. No unverified tracking or collection declarations were added. |
| High | REQUIRES MANUAL VERIFICATION | Local package scan found manifest files in 15 of 19 iOS plugin trees. No local wrapper manifest found for firebase_core, firebase_auth, flutter_tts or path_provider_foundation. Native Firebase SDKs may supply their own. Inspect actual bundled frameworks, signatures and merged Xcode privacy report. Missing wrapper files alone do not show a violation. |
| High | REQUIRES MANUAL VERIFICATION | Reconcile actual backend, SDK and WebView data with disclosures. Inventory phone/account, profile, GPS and selected region, uploaded media and audio, comments, device/session/push IDs, reading, search, voting, ad interactions and diagnostics. Document purposes, retention, deletion, identity linkage, recipients and tracking. Review Firebase API restrictions and server rules. Never put service account keys, APNs keys or user secrets in assets or logs. |

References include [required reasons](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api), [SDK requirements](https://developer.apple.com/support/third-party-SDK-requirements/) and [tracking rules](https://developer.apple.com/app-store/user-privacy-and-data-use/).

## 10. Platform-specific changes

| Priority | Status | Evidence |
|---|---|---|
| Medium | PASS | `lib/screens/home_screen.dart` now returns at the iOS root before the Android exit prompt or SystemNavigator.pop. Secondary tab back handling remains first. Existing Android behavior remains covered by tests. Verify iOS swipe-back separately. |
| Low | NOT APPLICABLE | `lib/main.dart` only configures Android's picker when the implementation is ImagePickerAndroid. `app_update_service.dart` skips Play updates outside Android. No App Store update flow until a listing exists. Play download constants have no active call sites found. Verify website fallback on iPhones. |
| Medium | PASS | iOS uses `VideoWatermarkBridge.swift` for export and a Flutter channel for app links. Share sheet origin helpers support iPad popovers. No Android native channel or package ID changed. |

## 11. Feature verification matrix

All rows here require hands-on confirmation. Static code and unit tests cannot show the final iOS presentation.

| Feature and evidence | Priority | Status | Verification and expected result |
|---|---|---|---|
| Native launch, Flutter splash, app icons | Medium | REQUIRES MANUAL VERIFICATION | All 25 referenced AppIcon files matched dimensions. 1024 artwork is RGB without alpha. LaunchScreen.storyboard uses three 1×1 LaunchImage placeholders on white. Check for a white flash before the Flutter logo. No new artwork substituted. |
| Home, Spotlight, Local, pagination and saved stories | High | REQUIRES MANUAL VERIFICATION | Cold start, close to Home, district change, English/Telugu, long titles, refresh and next page without duplicates. Save, relaunch offline and check cache isolation on logout. |
| Guest, login, profile, deletion | High | REQUIRES MANUAL VERIFICATION | Browse with push disabled on a clean device. Verify phone challenge, reCAPTCHA return, token exchange, photo edit, expired session, logout, reinstall and approved test account deletion. |
| Polls and voting | High | REQUIRES MANUAL VERIFICATION | Verify geographic eligibility with approximate or denied location, guest credential recovery, duplicate vote rejection, result refresh and link entry. Use test polls. |
| Citizen reporting and uploads | High | REQUIRES MANUAL VERIFICATION | Test guest gate, limited Photos, camera, HEIC, portrait HEVC/MOV with audio, iCloud downloads, multiple uploads, network loss and retry. Verify correct server ordering, playback and moderation. |
| Video, YouTube, TTS | High | REQUIRES MANUAL VERIFICATION | Test WebView embeds, inline/full-screen transitions, silent switch, headphones, voice availability, interruptions and controller disposal while scrolling. Verify no duplicate audio on resume. |
| Sharing, images, watermark | High | REQUIRES MANUAL VERIFICATION | Open, dismiss and complete a share on iPhone and iPad. Test long text, image export, rotated and silent clips, shorter audio tracks, failed saves, low storage and concurrent exports. Verify output in Photos. |
| Links, push, notification inbox | High | REQUIRES MANUAL VERIFICATION | Test valid, invalid and repeated targets at cold launch, in background and while active. One tap should open one destination with a usable Back route. |
| Ads and booking | High | REQUIRES MANUAL VERIFICATION | Validate fallback versus managed delivery, pacing, mute, viewability, click, dismissal and external destinations. Verify events with test inventory. |
| Location, connectivity, lifecycle | High | REQUIRES MANUAL VERIFICATION | Change GPS permission and manual location, disconnect mid-page, switch Wi-Fi/cellular, return from background and retry. Preserve page and user input without duplicate posts or stale local news. |
| Interface and accessibility | Medium | REQUIRES MANUAL VERIFICATION | Static scan of 49 Dart files under lib/screens found 41 with Scaffold, 16 with SafeArea, 3 with viewInsets, 3 with PopScope and 2 with explicit Semantics. Shared widgets can supply these. Test small and large iPhones, notch/Dynamic Island, iPad multitasking, keyboard, status/home bars, bottom tabs, interactive pop, dark/light and VoiceOver. Check Spotlight's explicit noScaling text and action buttons at maximum Dynamic Type. |
| Rotation and memory | Medium | REQUIRES MANUAL VERIFICATION | Dart requests portrait up/down while the iPhone plist permits upright portrait and landscapes, iPad all four. Check launch, fullscreen playback, keyboard and restoration before changing orientation policy. Use Instruments on long feed, image, upload and video sessions. |

### Notification and device audit

**High · REQUIRES MANUAL VERIFICATION** — `main.dart` mounts the UI before notification setup. `notification_service.dart` initializes Firebase with a timeout, defers OS authorization until article loading, and registers the background entry point. Local Darwin initialization avoids an early prompt. AppDelegate supplies the notification center delegate. Foreground messages are filtered, deduplicated and presented via a pill and quiet list entry. Background taps use onMessageOpenedApp, cold taps use getInitialMessage and local taps include getNotificationAppLaunchDetails. Verify permission denied, authorized, app preference off/on, delayed token, network failure, token rotation, logout and subsequent account switch.

**High · NEEDS CONFIGURATION** — `fcm_token.dart` waits for APNs before FCM on iOS. Early fetch has a three-second outer timeout versus five seconds of polling. The refresh listener is installed after that attempt. Verify late-token recovery and that opt-out wins any concurrent refresh. No push should be needed for first frame. `ApiService.registerGuestDevice` returns without posting if no token, which can leave a fresh install without a guest secret. Test dependent operations including polls and login with no APNs. If blocked, agree a token-independent guest contract with backend owners before changing payloads.

**High · REQUIRES MANUAL VERIFICATION** — `AppState` stores the device ID in secure storage with a preferences fallback and keeps installation and session credentials in secure storage. Guest POST `/api/v1/notifications/guest-device/` carries device type, installed version, language, preference and available region. Logged-in POST `/api/v1/notifications/device-token/` handles session handoff and 403 recovery. Startup, splash and refresh can register repeatedly. Message deduplication does not guarantee unique backend records. Verify idempotent upsert by installation and token, one active owner, invalidation of superseded tokens and no post-logout personal delivery. No production writes performed.

### Universal Links

**High · FAIL** — Both `https://vaaradhinews.com/.well-known/apple-app-site-association` and `https://www.vaaradhinews.com/.well-known/apple-app-site-association` returned 200 application/json without the Runner identifier. Website configuration is required. `ShareContentBuilder` accepts trusted HTTPS share URLs and builds canonical links including article slug and UGC ID. Template paths cover article, poster, poll, ugc, video and short. Check real CMS redirects and app-install fallback for each. Add any additional intended web routes to both resolver and hosted files only after confirming website support.

**Medium · PASS** — `DeepLinkBridge` consumes one launch URL and forwards later links via scene callbacks. Flutter's automatic handler is disabled. `varadhi://` and the `vaaradhi://advertise-with-us` route are registered separately from the encoded Firebase callback. The Dart resolver and navigation gate hold pending destinations and suppress matching dispatches for two seconds. Test hostile schemes, repeated pushes, warm custom links and Firebase redirects. Do not use a custom scheme as proof of identity. Android assetlinks and intent filters remain untouched.

## 12. App Store risk register

| Priority | Status | Decision needed |
|---|---|---|
| High | REQUIRES MANUAL VERIFICATION | Custom ad repository uses `/api/v1/ads/` and optionally `/api/v1/ads/decision/` with device targeting, request coalescing and cached results. Dio adds session identity when available. AdManager, AdPacer and viewability widgets manage exposures and event deduplication. Validate per-exposure counts after scroll, background and session rotation. Confirm what partners receive, including embedded YouTube pages. |
| High | REQUIRES MANUAL VERIFICATION | No dedicated IDFA or third-party ad network SDK found in Flutter dependencies. No demonstrated need for SKAdNetwork entries or ATT prompt. Confirm no cross-company data linkage, broker sharing or tracking in creatives before release. If tracking exists, block it pending authorization and implement the required disclosures. Review booking and payments for in-app advertising against guideline 3.1 before enabling purchases. |
| High | REQUIRES MANUAL VERIFICATION | UGC requires filtering, accessible reporting, timely moderation, blocking and reachable support. Check Spotlight feedback, comment blocking and enforcement across devices and surfaces. Verify news attribution, publishing rights, music, image, video and user licensing, corrections, takedowns and visibly labeled age-appropriate ads. |
| High | REQUIRES MANUAL VERIFICATION | Settings/Profile expose deletion. Check `/api/v1/accounts/delete-request/` and fallback `/api/v1/auth/account/deletion-request/` with an authorized disposable account. Verify completion, deletion of associated UGC or justified retention, revocation and user confirmation. A pending request alone is insufficient evidence. Keep guest news available. Phone authentication alone does not indicate a social login requirement. Reassess guideline 4.8 if third-party sign-in is added. |
| High | NEEDS CONFIGURATION | Existing CMS privacy-policy screen needs a working public URL and matching disclosures. Supply support contact and public support URL. Complete age rating for news, advertising and UGC. Provide App Review access to gated features and a legitimate OTP review path. |

Review [Apple's current guidelines](https://developer.apple.com/app-store/review/guidelines/) including 1.2, 2.5, 3.1, 4.8, 5.1 and 5.2, and [in-app deletion guidance](https://developer.apple.com/support/offering-account-deletion-in-your-app/).

## 13–14. Safe changes and files modified

| Priority | Status | File and change |
|---|---|---|
| High | NEEDS CONFIGURATION | `ios/Flutter/Debug.xcconfig`, `ios/Flutter/Personal.xcconfig.example` and `ios/Runner.xcodeproj/project.pbxproj` add an optional local Debug override. Default Debug still selects Runner.entitlements. Profile and Release reference it directly. Test both modes in Xcode. |
| High | PASS | `.gitignore` excludes the local override, p8, p12 and provisioning files. Ignore patterns cannot protect files already tracked or forcibly added. Store credentials outside the working tree. |
| Medium | PASS | `ios/Runner/Info.plist` clarifies when location is used. `ios/Runner/PrivacyInfo.xcprivacy` and Runner resources declare app preferences usage. Final disclosure review remains open. |
| High | PASS | `tool/ios_readiness.py` and `tool/test_ios_readiness.py` validate per-configuration signing defaults, Runner identity, project alignment, resources and privacy reason. Static checks cannot evaluate Xcode overrides or verify remote credentials. |
| Medium | REQUIRES MANUAL VERIFICATION | `lib/screens/home_screen.dart` and `test/navigation_test.dart` isolate root exit behavior on iOS. `test/spotlight_primary_feed_test.dart` resets the shared navigation debounce before and after tests and restores pixel ratio. No production change to Spotlight or debounce timing. |
| Low | PASS | `IOS_READINESS_REPORT.md` records baseline, changes, checks and release procedure. No project regeneration, production operations, dependency changes, signing identities, Android native edits or backend changes. |

## 15. Windows validation

| Priority | Status | Evidence |
|---|---|---|
| Low | NEEDS CONFIGURATION | `flutter doctor -v` exited 0 with two categories flagged. Android licenses are incomplete and Visual Studio for Windows desktop is missing. Neither supplies Xcode. Do not accept licenses automatically. |
| Medium | PASS | `flutter pub get` and `flutter pub outdated` exited 0. No pubspec.lock changes. |
| High | PASS | Initial `flutter analyze` and final `flutter analyze --no-pub` both exited 0 with no issues. |
| High | FAIL | First `flutter test --reporter expanded` ran across an edit to Home and the new test. 1,661 passed and the iOS back test found a SnackBar. This result describes a mixed working tree. |
| High | PASS | A fresh `flutter test --no-pub test/navigation_test.dart test/spotlight_primary_feed_test.dart` passed all 19 cases, including Android exit, iOS non-exit and the Spotlight back regression. |
| Medium | PASS | Parsed native plists, entitlements, privacy manifest, workspace, scheme and storyboards. Checked both new Xcode reference IDs and confirmed the Runner resource phase lists Firebase, privacy, assets and launch storyboard. Git diff whitespace check passed. |
| High | PASS | `python tool/ios_readiness.py` and `python -m unittest discover -s tool -p test_ios_readiness.py` passed locally. 11 tests total. |
| High | FAIL | `python tool/ios_readiness.py --check-live` failed for both hosts. See section 11. |
| High | FAIL | [GitHub macOS run for c03b17a](https://github.com/srinivas3006/ios_version/actions/runs/50108328435) passed dependency, static, Python and analysis steps. Flutter failed at test/spotlight_primary_feed_test.dart:287 when the second Home launch could not find spotlight_home_btn. A preceding push can leave AppNavigator's real-time 375 ms debounce active across tests. The run skipped both builds and XCTest. The existing workflow predates the changes in this report. |

## 16. macOS validation pending

**High · REQUIRES MACOS** — Use a Mac with Flutter 3.44.6, a compatible Xcode, an installed iOS Simulator runtime and CocoaPods available for native fallback. Transfer this working tree including new files or use a reviewed commit containing them. Do not reuse Windows-generated Flutter caches. From the project root on the Mac, run the following.

```bash
flutter doctor -v
xcodebuild -version
xcodebuild -showsdks
pod --version
flutter pub get
python3 tool/ios_readiness.py
python3 -m unittest discover -s tool -p test_ios_readiness.py
flutter analyze --no-pub
flutter test --no-pub
open -a Simulator
flutter devices
flutter build ios --simulator
if [ -f ios/Podfile ]; then (cd ios && pod install); fi
open ios/Runner.xcworkspace
flutter run
```

1. In Xcode Settings, install an iOS runtime if needed. Select Runner scheme and an available iPhone simulator. With multiple devices use `flutter run -d "$SIMULATOR_UDID"` after setting the ID from `flutter devices`. Verify splash, initial feed and phone auth fallback.
2. Use the workspace, Runner project and **TARGETS → Runner**, not RunnerTests or the project-level settings. Let Flutter generate the Swift package and any Podfile. If pod resolution fails, check CocoaPods installation, run `flutter pub get` and then `(cd ios && pod install --repo-update)` only when the Podfile exists and stale specs are indicated. Reopen the workspace. Do not use pod init or remove the lockfile. Resolve package errors via Xcode File → Packages → Resolve Package Versions. Confirm the selected command-line tools point to the installed Xcode.
3. Run `bash tool/ios_simulator_tests.sh` for XCTest and `flutter build ios --release --no-codesign --no-pub` for compilation. Inspect Runner.app for the expected Firebase plist and privacy manifest. Run the existing `.github/workflows/ios.yml` on the reviewed revision to collect simulator and unsigned artifacts. Never distribute an unsigned app as a phone installation.
4. Windows cannot execute these Xcode or Simulator steps, CocoaPods integration against Xcode, native iOS Flutter builds/runs, Apple signing, XCTest, Instruments or Organizer validation. An existing CI job can run them remotely only for code it receives.

### Personal Team on a physical phone

**Medium · REQUIRES MACOS** — Use the simulator first. Personal signing can register an identifier against the wrong team. Do not reserve the production ID on a personal account. If the intended owner cannot provision it, use an approved separate development identifier and matching iOS registration in the same Firebase project in an isolated checkout, or stay on the simulator. Do not commit an ID or Firebase substitution.

1. Sign in at Xcode Settings → Accounts. Connect and unlock the phone, trust the Mac, pair it in Devices and Simulators and enable Settings → Privacy & Security → Developer Mode when prompted. Restart and confirm. Select the phone as run destination.
2. Run `cp -n ios/Flutter/Personal.xcconfig.example ios/Flutter/Personal.local.xcconfig`. In the local file uncomment DEVELOPMENT_TEAM and set the actual Personal Team identifier. In Runner → Signing & Capabilities → Debug verify Automatically manage signing and the intended Personal Team. Check the diff if Xcode writes project settings. Do not remove production capabilities or change All configurations.
3. Inspect `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Debug -showBuildSettings` locally. Check the Runner team, ID, automatic signing and empty CODE_SIGN_ENTITLEMENTS. The override omits explicit Keychain groups, APNs and associated domains in Debug only. Verify secure storage fallback and auth separately. If a capability or identifier still fails, inspect the profile and effective settings, then use the simulator until eligible. Avoid revoking certificates.
4. Press Run or use `flutter run -d "$IPHONE_UDID"`. Trust the developer profile in General → VPN & Device Management if prompted. Rebuild if the short-lived profile expires. Verify offline launch and feed with notifications unavailable.
5. Rename the local override to an unused filename outside the project before paid-device tests. Recheck Debug, Profile and Release all resolve to Runner/Runner.entitlements. Keep Developer Mode, signing certificates and provisioning data on authorized devices only.

See [Flutter iOS deployment](https://docs.flutter.dev/deployment/ios) and [Flutter Swift Package Manager integration](https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers).

## 17. After paid membership activates

**Critical · REQUIRES PAID MEMBERSHIP** — An authorized team member must do these steps. No purchase, account transfer, certificate creation or upload is part of this audit.

1. Confirm the organization's active team and Team ID in Apple Developer → Membership. In Certificates, Identifiers & Profiles → Identifiers, find an existing explicit App ID first. If available to the correct owner, register `com.vaaradhi.vaaradhi` as an explicit App ID. If unavailable stop and resolve ownership before changing Apple, Firebase, links or Xcode.
2. Enable Push Notifications and Associated Domains on the App ID. In Runner → Signing & Capabilities verify the same team, automatic signing, Push Notifications, Associated Domains and Background Modes → Remote notifications. Check Keychain access group against the signed prefix. Review Firebase's Background fetch recommendation against the intended background data handler. Current Info.plist enables remote-notification only. Do not enable unrelated background modes.
3. Use Xcode Manage Certificates for Apple Development on registered devices. Automatic signing can manage development profiles and distribution signing. For manual signing use the exact App ID, registered UDIDs and Apple Development certificate for development, Apple Distribution certificate and App Store Connect profile for release. Regenerate affected profiles after capability changes. Check that both certificates have corresponding private keys in the authorized Keychain. Keep signing assets out of Git.
4. In App Store Connect → My Apps → + → New App, choose iOS, approved name, primary language, matching registered Bundle ID, unique internal SKU and authorized users. Record the assigned numeric Apple ID securely for release automation. Do not substitute the Firebase App ID.

## 18. Manual service configuration

### Firebase and phone auth

**High · REQUIRES MANUAL VERIFICATION** — In Firebase Console open **vaaradhi-8e964** → Project settings → General → Your apps. Match each package and App ID to section 5. If a file is stale, download the matching iOS **GoogleService-Info.plist** and compare locally before replacing `ios/Runner/GoogleService-Info.plist`. Verify Runner target membership and exactly one Copy Bundle Resources entry. For comparison only, download Android **google-services.json** from the `com.varadhi` registration. Leave the live Android file unchanged. Do not run a platform generator over both apps.

Check Authentication → Sign-in method → Phone, authorized domains, API restrictions for the reCAPTCHA fallback and test phone numbers. Keep Firebase delegate proxy behavior enabled. Confirm the encoded App ID callback returns through the scene delegate. On test devices verify Firebase.app().options.projectId and appId match the expected client in Debug and signed Release without logging secrets. Test silent verification on a phone and fallback with background refresh disabled. See [Firebase phone authentication](https://firebase.google.com/docs/auth/ios/phone-auth).

### APNs and messaging

**High · REQUIRES PAID MEMBERSHIP** — Check existing authorized APNs keys before creating another. Apple Developer → Keys → + → Apple Push Notifications service. Select the correct scope, topic and environment for this app. Record the Key ID and Team ID. Store the single-download .p8 in approved secure storage outside the repository. In Firebase Project settings → Cloud Messaging → Apple app configuration select the matching iOS app and upload the authorized APNs authentication key with both IDs. Cover sandbox and production with appropriately scoped keys. Do not revoke working keys.

Inspect the signed app with `codesign -d --entitlements :- "$APP_PATH"`. Verify development versus distribution aps-environment in the corresponding signed artifacts, application-identifier, associated domains and Keychain groups. Confirm APNs registration before FCM token use. Test a designated device only, including sandbox Debug and production TestFlight, permission denied, foreground, background, normal termination, cold tap and version upgrade. Silent delivery is best effort. Do not expect background execution after force-quit. See [FCM setup](https://firebase.google.com/docs/cloud-messaging/flutter/client) and [Flutter message handling](https://firebase.google.com/docs/cloud-messaging/flutter/receive).

### Website association

**High · NEEDS CONFIGURATION** — Read the ten-character prefix from the signed application-identifier. Set APP_ID_PREFIX to that actual prefix. Do not publish the template placeholder.

```bash
python3 tool/ios_readiness.py --app-id-prefix "$APP_ID_PREFIX" --output-dir build/aasa
# After the web administrator merges and publishes the two generated entries
python3 tool/ios_readiness.py --app-id-prefix "$APP_ID_PREFIX" --check-live
```

Have the web administrator preserve any other apps and serve the generated entry under `/.well-known/apple-app-site-association` on **each** host, HTTPS 200, application/json, no extension, no redirects and no authentication. Keep Android's assetlinks.json intact. Allow for Apple CDN propagation, then reinstall a signed build and tap real links from Notes or Mail. Test website fallback when uninstalled. See [Apple associated domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains).

## 19. Build and distribution checklist

**Critical · REQUIRES PAID MEMBERSHIP** — Release is on hold until these gates are signed off. The commands below are instructions for the authorized Mac operator.

- [ ] Confirm clean reviewed revision, owner, production API, approved ad flags, Firebase registration, current [Apple SDK upload requirements](https://developer.apple.com/news/upcoming-requirements/), then use Xcode 26 or later with an eligible iOS 26 or newer SDK. Deployment target and build SDK are separate.
- [ ] Complete Windows and Mac validation, native tests, both entitlements checks and the feature matrix. Review physical-device memory, launch, accessibility, links, permission denial and push results. Verify Android regression coverage before merging.
- [ ] Verify marketing version 1.8.6 and build 25 are valid for this App Store Connect record. Choose a fresh monotonically increasing build number if already used. Prefer an approved iOS build override instead of changing Android release metadata.
- [ ] After signing approval run `flutter build ipa --release`. Inspect `build/ios/archive/Runner.xcarchive` in Xcode Organizer and the exported IPA in `build/ios/ipa/`. Verify signing, bundle version, icon, resources, SDK manifests and privacy report. Validate App and retain symbols securely.
- [ ] With explicit upload approval use Organizer → Distribute App → App Store Connect → Upload or Transporter. Review processing warnings and export compliance. Test internally in TestFlight, then submit for Beta App Review when needed for external testing. Include release notes and verify production APNs and Universal Links.
- [ ] Prepare localized description, keywords, categories, actual iPhone and supported iPad screenshots, copyright and news rights, support and privacy URLs, age rating, content rights, privacy answers, pricing, territories and release method.
- [ ] Supply reviewer contact, working backend, demo credentials or approved test login, OTP instructions, location fallback and steps for reporting, blocking, deletion and guest access. Provide credentials only through the secure App Review interface.
- [ ] Select the verified build, resolve all remaining findings and obtain final submission authorization. Submit for review, track feedback and release according to the approved rollout plan.
