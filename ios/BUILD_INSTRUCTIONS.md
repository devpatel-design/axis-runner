# Axis — iOS Build & App Store Submission Guide

This project was configured for iOS from Windows (no Xcode/macOS available in
that environment), so every step below that touches Xcode, code signing,
simulators/devices, or IPA export **must be run on a Mac**. Everything else
(Dart code, `Info.plist`, project settings, icons, launch screen, Podfile,
CI workflow) is already done and checked into the repo.

## 1. Prerequisites (on the Mac)

- Xcode 15+ (latest stable recommended) from the Mac App Store
- Xcode Command Line Tools: `xcode-select --install`
- CocoaPods: `sudo gem install cocoapods`
- Flutter SDK (stable channel), matching what was used here: `3.44.x`
- An Apple Developer Program account (needed for device testing beyond 7
  days and mandatory for App Store submission)

## 2. First-time setup

```bash
git clone <your-repo-url>
cd axis_flutter
flutter pub get
cd ios
pod install --repo-update
cd ..
open ios/Runner.xcworkspace
```

**Always open `Runner.xcworkspace`, never `Runner.xcodeproj`** — CocoaPods
dependencies (`webview_flutter_wkwebview`, `wakelock_plus`) are only wired up
correctly through the workspace.

## 3. Configure signing in Xcode

1. Select the `Runner` project → `Runner` target → **Signing & Capabilities**.
2. Check **Automatically manage signing**.
3. Choose your Team from the dropdown (create/join one at
   [developer.apple.com](https://developer.apple.com) if you haven't).
4. The bundle identifier is already set to `com.axisrunner.game` — change it
   in this same tab if you need a different one (must be unique on the
   App Store / your account). If you change it, also update it in
   `ios/Runner.xcodeproj/project.pbxproj`'s `PRODUCT_BUNDLE_IDENTIFIER` and in
   the `signed-archive` job's `ExportOptions.plist` template inside
   `.github/workflows/ios-build.yml`.
5. Repeat for the `RunnerTests` target if you plan to run unit tests.

## 4. Run on Simulator / a real device

- Simulator: pick any iPhone/iPad simulator in Xcode's device dropdown, press
  **Run**, or from the CLI: `flutter run -d "iPhone 15"`.
- Physical device: plug in via cable, trust the computer on the device, pick
  it as the run destination, press **Run**. First run on a personal team
  requires trusting the developer certificate on-device under
  **Settings → General → VPN & Device Management**.

Test both:
- An iPhone (portrait lock, notch/Dynamic Island safe areas, haptics on
  crash/coin pickup, tilt steering if enabled in Settings)
- An iPad (same portrait lock — the app intentionally does **not** support
  Split View/Slide Over, matching the Android app's single-orientation,
  full-screen game experience via `UIRequiresFullScreen`)

## 5. Build a release IPA locally

```bash
flutter build ipa --release
```

This produces `build/ios/ipa/axis_runner.ipa`, using whatever signing Xcode
is configured with (see step 3). If `flutter build ipa` complains about
signing, open the workspace once in Xcode first and let it resolve signing,
then retry.

Alternatively, from Xcode: **Product → Archive**, then in the Organizer
window that opens, **Distribute App** → choose *App Store Connect* / *Ad Hoc*
/ *Development* depending on your goal, and follow the export wizard.

## 6. Submit to App Store Connect

1. Create the app record at [appstoreconnect.apple.com](https://appstoreconnect.apple.com)
   if you haven't (bundle ID `com.axisrunner.game`, name "Axis").
2. Upload the IPA either via **Xcode Organizer → Distribute App → App Store
   Connect**, or via **Transporter** (Mac App Store app) pointing at the
   `.ipa` from step 5.
3. In App Store Connect, fill in:
   - Screenshots (6.7", 6.1", 5.5" iPhone + 12.9" iPad sizes — capture from
     Simulator with **Cmd+S**)
   - Privacy details: the app requests **Motion & Fitness** data (device
     tilt, only when the player turns on Tilt controls in-game) and nothing
     else — no camera, microphone, photos, contacts, location, or tracking.
     `ITSAppUsesNonExemptEncryption` is already set to `false` so you won't
     be asked the export-compliance question at upload time.
   - Age rating, description, keywords, support URL, etc.
4. Submit the build for review once processing finishes (~15–60 min after
   upload).

## 7. Building in CI instead (no Mac needed day-to-day)

`.github/workflows/ios-build.yml` runs on GitHub's macOS runners:

- **Every push/PR** to `lib/`, `ios/`, `assets/`, or `pubspec.yaml`: an
  unsigned `flutter build ios --no-codesign` sanity check — catches Dart/Xcode
  compile errors immediately, no secrets required.
- **Manual run** (`Actions` tab → `iOS Build & IPA` → `Run workflow`): full
  signed archive + IPA export, uploaded as a workflow artifact.

To enable the signed build, add these repository secrets
(`Settings → Secrets and variables → Actions`):

| Secret | What it is |
|---|---|
| `IOS_DIST_CERT_P12_BASE64` | Your Distribution certificate + private key, exported from Keychain Access as `.p12`, then `base64 -i cert.p12 \| pbcopy` |
| `IOS_DIST_CERT_PASSWORD` | The password you set when exporting the `.p12` |
| `IOS_PROVISION_PROFILE_BASE64` | An App Store (or Ad Hoc) provisioning profile for `com.axisrunner.game`, downloaded from developer.apple.com, then `base64 -i profile.mobileprovision \| pbcopy` |
| `IOS_PROVISIONING_PROFILE_NAME` | The exact profile **name** (not filename) as shown in developer.apple.com |
| `IOS_CODE_SIGN_IDENTITY` | Usually `Apple Distribution: <Your Name/Org> (TEAMID)` — find it via `security find-identity -v -p codesigning` on your Mac |
| `IOS_DEVELOPMENT_TEAM_ID` | Your 10-character Apple Developer Team ID |
| `IOS_CI_KEYCHAIN_PASSWORD` | Any password you make up — only used to lock/unlock the temporary CI keychain |

The exported IPA still needs a manual upload to App Store Connect (via
Transporter or `xcrun altool`/`notarytool` in a follow-up step) unless you
extend the workflow with an App Store Connect API key and an upload action.

## What was changed for iOS (summary)

- Scaffolded `ios/` via `flutter create --platforms=ios .` — Android files
  and `lib/main.dart` were untouched.
- `Info.plist`: portrait-only orientation lock (matching the Dart-level
  lock), hidden status bar, `UIRequiresFullScreen` (keeps the portrait lock
  effective on iPad, mirroring the Android app's fixed-orientation
  behavior), `NSMotionUsageDescription` (required for the in-game tilt
  steering control — WKWebView blocks `deviceorientation`/`devicemotion`
  events entirely without it), `ITSAppUsesNonExemptEncryption=false`.
- `AppDelegate.swift` + `Main.storyboard`: added `AxisFlutterViewController`,
  a `FlutterViewController` subclass that hides the home indicator and
  defers edge-swipe system gestures, matching Android's immersive-sticky
  fullscreen mode.
- `lib/main.dart`: platform-aware immersive mode setup (`immersiveSticky` is
  Android-only); added a `navigator.vibrate` → `HapticFeedback` JS bridge so
  the game's haptic feedback on crashes/pickups works on iOS, where
  WKWebView has no Vibration API at all; disabled the WKWebView
  back/forward edge-swipe gesture so it doesn't fight the game's own
  swipe-to-move controls.
- `pubspec.yaml`: added `webview_flutter_wkwebview` as an explicit
  dependency (needed to reach the WebKit-specific controller APIs above),
  `remove_alpha_ios: true` for `flutter_launcher_icons` (App Store rejects
  icons with an alpha channel).
- Generated the full iOS app icon set from `assets/icon/icon.png` and a
  matching dark launch screen (previously the stock white Flutter splash).
- Bundle identifier set to `com.axisrunner.game`, matching the Android
  `applicationId`.
- Camera, Microphone, Photos, and Notifications permissions were **not**
  added — nothing in the app (Dart or the bundled HTML5 game) touches any
  of those APIs, and declaring unused permission strings is itself an App
  Review risk. Motion is the one real permission this app needs.
