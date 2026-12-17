# iOS setup: Firebase, push, deep links

See [current implementation and validation status](IOS_READINESS_REVIEW.md) before following this account setup guide.

What the code already has, and the keys and settings still needed outside it.

## Already in the code

| Piece | Where |
| --- | --- |
| Firebase config for `com.vaaradhi.vaaradhi` (project `vaaradhi-8e964`) | `ios/Runner/GoogleService-Info.plist`, in the Runner target |
| Phone Auth reCAPTCHA callback scheme | `CFBundleURLTypes` in `ios/Runner/Info.plist` |
| `varadhi://` links and `vaaradhi://advertise-with-us` | `CFBundleURLTypes` in `Info.plist`, forwarded by `DeepLinkBridge` |
| Push background mode (`remote-notification`) | `UIBackgroundModes` in `Info.plist` |
| Flutter's own deep-link routing off (as on Android) | `FlutterDeepLinkingEnabled = false` in `Info.plist` |
| Push + Universal Links entitlements | `ios/Runner/Runner.entitlements` |
| Link handling (cold start and while open) | `DeepLinkBridge` in `ios/Runner/AppDelegate.swift` |
| FCM token waits for the APNs token on iOS | `lib/services/fcm_token.dart` |

## Keys and settings needed (in this order)

1. **Team ID**: 10 characters, from developer.apple.com → Account → Membership.
2. **App ID capabilities**: developer.apple.com → Certificates, Identifiers & Profiles → Identifiers →
   `com.vaaradhi.vaaradhi` → enable **Push Notifications** and **Associated Domains**. Do this
   *before* creating the provisioning profile, or the build fails signing because the profile lacks the
   entitlements.
3. **APNs key** (`.p8`, Key ID): Keys → + → Apple Push Notifications service. Download once.
   Upload it in Firebase Console → Project settings → Cloud Messaging → Apple app configuration →
   APNs Authentication Key, with the Key ID and Team ID. One key serves development and production.
   Phone Auth uses the same key for silent verification; without it, iOS falls back to reCAPTCHA.
4. **App Store Connect API key** (`.p8`, Key ID, Issuer ID, role App Manager): Users and Access →
   Integrations. Add it to Codemagic as the integration `vaaradhi_asc` (see `codemagic.yaml`).
5. **Universal Links file**: replace `TEAM_ID` in [`apple-app-site-association`](apple-app-site-association)
   and serve it, unchanged and without a `.json` extension, at both
   - `https://vaaradhinews.com/.well-known/apple-app-site-association`
   - `https://www.vaaradhinews.com/.well-known/apple-app-site-association`

   It must be HTTPS, return `200` with `Content-Type: application/json`, and not redirect. Apple's CDN
   caches it, so changes take up to a day to reach phones. Paths match the Android intent filter.
6. **Firebase Phone Auth test number** for App Review: Firebase Console → Authentication → Sign-in
   method → Phone → Phone numbers for testing.

## Checks on a TestFlight build

- `varadhi://article/<id>` typed in Safari opens the article (app closed, and app open).
- `vaaradhi://advertise-with-us` and `varadhi://advertise-with-us` open the booking screen from a cold launch and while the app is running.
- A `https://vaaradhinews.com/article/<id>` link tapped in Messages or WhatsApp opens the app, not Safari.
  (Typed in Safari's address bar it opens the website; that is iOS behaviour.)
- A push sent from the backend arrives; tapping it opens its target, from closed and from background.
- OTP login works, then resend and a wrong code.
