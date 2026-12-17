# Vaaradhi iOS readiness - implementation status

Updated 24 November 2026. Local `master` was fast-forwarded from `4e2c9f1` to [GitHub `master` at `05c3d4b`](https://github.com/srinivas3006/varradhi-_my_version/commit/05c3d4b61dfe0f3aed2a8805d19fed1ba31c9389). The existing iOS work was reapplied on top. The shared app version remains `1.8.6+25`. This Windows host cannot compile or run the iOS target.

## What's new for iOS in this update

The 15 incoming commits change the shared Flutter app and its tests. The upstream range contains zero changes under `ios/` or `android/`.

| Feature | iOS status and release check |
| --- | --- |
| Ads and Advertise With Us | Shared image/video ad UI, playback, viewability events, ad frequency, search placements and booking navigation are included. Added native support for `vaaradhi://advertise-with-us` alongside the existing `varadhi://` route. Check cold and warm entry, booking, video mute/audio, background/resume, click-through and backend event delivery on iPhone and iPad. |
| Polls | Shared geographic eligibility, multi-option voting, legacy vote support, result refresh, and links through Spotlight, search and push are included. Repeat the scenarios in [the poll phone checklist](../polls-phone-verification.txt) on a signed iPhone with guest and account sessions, including notifications off and location changes. |
| Citizen News | Shared multi-video selection and upload, publication ordering, and refresh on new published items are included. The iOS Photos, camera and microphone descriptions are already configured. Verify limited Photos access, iCloud-backed videos, camera `.mov`/HEVC files, up to 10 videos at 50 MB each, upload retry, and playback of uploaded media. |
| Push and local targeting | Shared push opt-out/opt-in and genuine-place targeting are included. Token enablement and registration use the iOS APNs-aware helper. On a signed phone, verify opt-out survives relaunch and logout, and re-enable restores delivery. Check delayed APNs registration, a fresh guest using polls, and notification taps in foreground, background and terminated states. |
| Feedback and reporting | The shared Profile feedback form and Spotlight content reports use `/api/v1/feedback/`, including installed app metadata. Verify real submission, content reference, guest versus account behavior, and error handling with the live backend. |
| Top Stories, Most Viewed and search | Shared Spotlight Top Stories, Home Most Viewed, paginated search, per-story language analytics, and GPS targeting are included. Verify API-backed results and empty states in Telugu and English on iPhone and iPad, plus denied and approximate location. |
| Branded sharing | The upstream app avoids rendering share cards while backgrounded. The local iPad share anchors, canonical video links, and native branded downloads are still present. Check share, dismissal, resume and Photos export on devices. |

The in-app update prompt still uses Google Play only. App Store update prompts would require an iOS implementation and an App Store listing if feature parity is required. The Codemagic signed pipeline already has a place for the app's numeric Apple ID.

## Validation performed on 24 November 2026

- Updated four lockfile entries to match Flutter `3.44.6`, the version pinned in both iOS CI workflows. `flutter pub get --offline --enforce-lockfile` passed.
- Strict Flutter analysis (`flutter analyze --no-pub --fatal-infos`) passed with no issues.
- All 1,661 Flutter cases passed across the full run and a focused rerun. The full run passed 1,660 cases and found one Home ad fallback assertion that sliced past the end of the source file. The corrected test file passed all 12 cases on rerun.
- The local iOS configuration validator and all eight Python validator tests passed. Both live Universal Link association checks failed because the hosted documents omit a valid Runner application identifier.
- Public production reads returned HTTP 200 and nonempty lists for Telugu Top Stories, Telugu Most Viewed and the unauthenticated poll list. Regional eligibility, authenticated state, voting, and feedback still need signed-device tests. [Top Stories endpoint](https://api.vaaradhinews.com/api/v1/feed/top-stories/?lang=te&limit=10) [Most Viewed endpoint](https://api.vaaradhinews.com/api/v1/feed/most-viewed/?lang=te&period=24h&limit=10) [Polls endpoint](https://api.vaaradhinews.com/api/v1/polls/)
- Added a native XCTest that checks both booking URL schemes and verifies the bridge leaves Firebase callback URLs available to Firebase. XCTest needs macOS/Xcode. Signed-device smoke tests also need Apple signing setup.

## Current result

**The identified local configuration and Dart defects are fixed. Release readiness still requires a successful macOS build, native/device testing, Apple setup, live domain association, and backend deletion verification.**

| Work | Status | Implementation |
| --- | --- | --- |
| Minimum deployment target | Fixed | iOS 15.0 in all project configurations; Runner and RunnerTests inherit it. |
| Photo selection permission | Fixed | `NSPhotoLibraryUsageDescription` added alongside add-only Photos, camera, microphone, and location descriptions. |
| iPad sharing | Fixed in code | All native share calls supply a nonempty origin within the Flutter view. Widget callers use their visible bounds; services use the current window centre. |
| Share cancellation | Fixed | Shared-content actions preserve native dismissal rather than report it as a completed share. |
| Video sharing links | Fixed | The Video tab now uses the canonical Vaaradhi URL builder instead of sharing a raw YouTube/CDN URL. |
| Notification delegate | Configured | AppDelegate is the notification centre delegate, allowing Flutter plugins to receive forwarded callbacks. Requires native tap testing. |
| Keychain | Configured | Explicit access group `$(AppIdentifierPrefix)com.vaaradhi.vaaradhi`. Signed persistence still requires device testing. |
| App version | Fixed | Login and guest registration read installed package metadata using `package_info_plus`, replacing hardcoded `1.0.0`. |
| Branded video downloads | Implemented; native verification pending | New AVFoundation bridge preserves orientation and audio tracks, overlays the bundled logo and label, and exports MP4. Export failure never saves an unbranded input. YouTube and streams remain excluded. |
| Existing test failures/lints | Fixed | Newline-sensitive source checks corrected; analyzer findings cleaned up. |
| macOS CI without Apple account | Prepared | GitHub Actions and Codemagic compile unsigned iOS, run strict analysis/Flutter tests, compile a simulator build, and run native XCTest. Neither remote workflow was executed in this session. |
| Local iOS validation | Passed | `python tool/ios_readiness.py` checks minimum targets, permissions, callback scheme, Firebase bundle ID, entitlements, and public link route coverage. |
| AASA deployment | Live check failed on both hosts | Both hosts returned association documents that lack a valid `com.vaaradhi.vaaradhi` application identifier. Publish the actual signed identifier and verify the public content routes on both hosts. |
| Account deletion guarantees | Backend verification pending | Current client/backend contract includes admin approval/rejection and content retention. A client-only change cannot guarantee deletion or truthfully promise a deadline. |

## Validation performed on 16 November 2026

- Full existing Flutter suite plus new tests: **1,455 passed, 0 failed**, in 3 minutes 5 seconds.
- Strict analyzer (`flutter analyze --no-pub --fatal-infos`): **no issues found**.
- Local iOS configuration validator: **passed**.
- Python validator syntax and eight validator tests: **passed** (including redirects, HTML fallback, wrong app identifiers, and unsafe output paths).
- `git diff --check`: passed.
- Native Swift/XCTest, IPA signing, TestFlight, APNs, Phone Auth callbacks, Photos permission prompts, and physical-device flows: **not run on Windows**.
- Both live AASA endpoints were unreachable during that pass. The 24 November check reached both hosts and found the identifier problem listed above.

Logs are under `.artifacts/ios-fixes-*.log` (ignored local artifacts).

## Files to review

- `ios/Runner.xcodeproj/project.pbxproj`: deployment target and native source registration.
- `ios/Runner/Info.plist`, `Runner.entitlements`, `AppDelegate.swift`: native setup.
- `ios/Runner/VideoWatermarkBridge.swift`: iOS branded video export.
- `ios/RunnerTests/RunnerTests.swift`: synthetic portrait-video export/visible-logo test and missing-logo failure test.
- `lib/services/sharing/share_sheet_origin.dart`: iPad anchor resolution.
- `lib/services/sharing/content_share_service.dart`, `lib/utils/share_service.dart`, and sharing widgets: origins and shared-content links.
- `lib/services/app_version.dart`, `lib/services/api_service.dart`: installed app version.
- `test/ios_sharing_test.dart`: iPad resized-window/widget anchors and version metadata.
- `.github/workflows/ios.yml`, `codemagic.yaml`, `tool/ios_simulator_tests.sh`: macOS validation.
- `tool/ios_readiness.py`: local validation and AASA hosting preparation/checks.

## Next phase: prove the native build without an Apple account

Run these commands on macOS with Xcode. App Store Connect uploads require Xcode 26 or later and the iOS 26 SDK or later. The app deployment target is iOS 15.0. [Apple upload requirements](https://developer.apple.com/news/upcoming-requirements/)

```sh
flutter pub get --enforce-lockfile
python3 tool/ios_readiness.py
flutter analyze --no-pub --fatal-infos
flutter test --no-pub
flutter build ios --release --no-codesign --no-pub
flutter build ios --simulator --debug --no-pub
bash tool/ios_simulator_tests.sh
```

Alternatively, run **iOS unsigned validation** in GitHub Actions after the changes reach the repository, or configure the existing Codemagic `ios-check` workflow. The GitHub workflow also runs on pushes to `main`/`master` and pull requests. This session did not push changes or launch external CI.

The native test checks portrait orientation and rendered logo pixels. Audio preservation, lengthy/HEVC video exports, actual gallery saves, share sheets on iPhone/iPad, and native link delivery still need runtime testing. Deprecated-but-supported AVFoundation APIs are used for compatibility with iOS 15; compile them with the configured Xcode version before declaring completion.

## Deep links: already implemented

```text
Externally tapped URL
  -> iOS custom scheme / Associated Domains
  -> DeepLinkBridge in AppDelegate.swift
  -> com.vaaradhi.vaaradhi/deep_links
  -> DeepLinkService
  -> NotificationDeepLinkResolver
  -> NotificationNavigationGate while Home loads
  -> NotificationService.navigateToTarget
```

- Custom schemes: **`varadhi://`** for existing routes and **`vaaradhi://advertise-with-us`** for the new booking entry point. The booking screen also accepts `varadhi://advertise-with-us`.
- iOS bundle: **`com.vaaradhi.vaaradhi`**.
- HTTPS hosts: **`vaaradhinews.com`** and **`www.vaaradhinews.com`**.
- Public content paths: `/article/<slug>/`, `/poster/<id>/`, `/poll/<id>/`, `/ugc/<id>/`, `/video/<id>/`, `/short/<id>/`.
- The resolver also supports category/screen targets through the custom scheme and notification data. Their HTTPS paths are not part of the current public association template.
- Parser compatibility strings such as `article://...` in push data are not separately registered external URL schemes. Use HTTPS or `varadhi://` externally.
- `FlutterDeepLinkingEnabled` stays false because the custom bridge owns routing. Do not add a second link-routing package without replacing that bridge.
- Android's store package `com.varadhi` is different from the iOS bundle; do not substitute it in the AASA.

### Prepare and verify the website association later

The signed app's actual `application-identifier` determines the prefix (normally Team ID). With that real 10-character prefix:

```sh
python3 tool/ios_readiness.py --app-id-prefix ACTUAL_ID1 --output-dir .artifacts/ios-link-hosting
```

`ACTUAL_ID1` above is an example placeholder; replace it. The script creates a `.well-known/apple-app-site-association` file under each host directory. It does not publish anything or modify the template with fake credentials.

Serve each file directly, as JSON over HTTPS with HTTP 200 and no redirect:

- `https://vaaradhinews.com/.well-known/apple-app-site-association`
- `https://www.vaaradhinews.com/.well-known/apple-app-site-association`

Then verify:

```sh
python3 tool/ios_readiness.py --app-id-prefix ACTUAL_ID1 --check-live
```

The checker verifies HTTP status, content type, size, application identifier, and expected routes. Apple's cached association and signed-device behavior still need testing. Test taps from Messages/Notes, not an HTTPS URL typed into Safari. Test every content route with the app terminated, backgrounded, and open.

The public website must also resolve each shared URL for users without the app, provide social preview metadata, and link to the proper store when a listing exists. Website backend access was not available here. Installation does not automatically restore a previously tapped content link; deferred linking would require a separate implementation.

### Push payload example

```json
{
  "message": {
    "token": "IOS_DEVICE_FCM_TOKEN",
    "notification": {"title": "News headline", "body": "Read the story"},
    "data": {
      "notification_id": "UNIQUE_BACKEND_NOTIFICATION_ID",
      "content_type": "article",
      "content_slug": "REAL_ARTICLE_SLUG",
      "deep_link": "https://vaaradhinews.com/article/REAL_ARTICLE_SLUG/"
    }
  }
}
```

A relative path in notification data is also supported. AASA controls externally tapped HTTPS links; it is not required to parse an already-delivered push payload. APNs setup is separately required for push delivery.

## Deferred Apple work

1. Confirm Developer membership, Team ID/application identifier prefix, and the App ID `com.vaaradhi.vaaradhi`.
2. Enable Push Notifications and Associated Domains, then create matching signing profiles.
3. Upload the APNs authentication key, Key ID, and Team ID to the Firebase iOS app. Verify Phone Auth provider settings and a review/test phone number.
4. Create the App Store Connect app record. Set the numeric `APP_STORE_APPLE_ID` and configure `vaaradhi_asc` in Codemagic. The signed workflow intentionally fails when the Apple ID is still a placeholder.
5. Validate signed-device FCM, OTP/reCAPTCHA, session persistence, Photos, uploads, playback, TTS, location, deep links, and iPad sharing.
6. Review the Xcode archive privacy report and SDK manifests, complete privacy disclosures/screenshots/review access/age rating/support URLs, then distribute through TestFlight.

Keep signing/private keys outside source control. The source Firebase plist contains public app configuration identifiers, not an APNs or signing private key.

## External backend work still required

Apple credentials are not the only external dependency. This repository contains the mobile client, not the production website/account-deletion implementation.

- Confirm real account deletion completes within a disclosed reasonable period and sends completion confirmation. Manual processing is allowed; indefinite or discretionary rejection is a release concern.
- Confirm associated user-generated content and other personal data are deleted except justified retention. Existing client copy promises retention/anonymization; changing copy alone would not change that backend behavior.
- Verify guest/session data deletion expectations, reporting/blocking enforcement, and the support/privacy pages against the running service.
- Publish AASA and public content fallback pages on both hosts when identifiers are available.

## Primary references

- [Apple: Associated domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains)
- [Flutter: Swift Package Manager](https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers)
- [Firebase: Flutter messaging setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)
- [Firebase: Phone authentication on Apple platforms](https://firebase.google.com/docs/auth/ios/phone-auth)
- [Apple: Account deletion guidance](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)
- [Apple: Offline video composition with Core Animation](https://developer.apple.com/documentation/avfoundation/avvideocomposition/animationtool)

The initial audit baseline was 1,450 passed / 2 failed and 17 analyzer findings. Those Dart issues were addressed in this implementation; they should not be confused with still-pending native verification.
