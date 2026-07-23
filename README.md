# Axis — Flutter App

A real Flutter app (Android + iOS, single Dart codebase) that wraps the Axis
game in a fullscreen native WebView shell. The game itself is 100% local —
no network calls, no backend, no login — so this is genuinely offline.

## What's already done for you
- `lib/main.dart` — the whole app: immersive fullscreen, portrait lock,
  screen-stays-on during play (wakelock), a branded loading screen, and an
  error/retry screen if something ever fails to load.
- `assets/game/index.html` — the game, bundled locally into the app.
- `android/` — a **complete, real** Android Gradle project. Opens directly
  in Android Studio.
- App icon already generated at all required Android resolutions
  (`android/app/src/main/res/mipmap-*`) and as a 1024×1024 master
  (`assets/icon/icon.png`) for iOS.
- `pubspec.yaml` — dependencies (`webview_flutter`, `wakelock_plus`) and
  `flutter_launcher_icons` config, ready to regenerate icons any time you
  swap `assets/icon/icon.png`.

## What you need to do yourself, and why
This project was built in a sandboxed environment with no access to
Google's Android SDK servers, no Xcode, and no macOS — so none of this
could be *compiled or tested* here. That means:

1. **You must run `flutter pub get` yourself** (needs pub.dev access).
2. **The `ios/` folder isn't included.** Real Xcode projects are fragile,
   near-binary files (`project.pbxproj`) — hand-writing one with no way to
   open/verify it in Xcode is far more likely to hand you something broken
   than something that works. Generating it is one command (below) and
   takes 10 seconds, guaranteed correct, since it comes straight from your
   own Flutter install.
3. **Building actually requires Android Studio (Android) and a Mac with
   Xcode (iOS)** — no way around this for anyone, sandboxed AI or not.

## Setup (do this once)

```bash
# 1. Install Flutter: https://docs.flutter.dev/get-started/install
flutter doctor          # confirms Android/iOS toolchains are ready

# 2. From inside this project folder:
flutter pub get

# 3. Generate the iOS project (only possible with Flutter installed — do this on a Mac if you want to build iOS there; harmless to run on any OS to create the folder structure, but you'll need to open/build it on a Mac):
flutter create --platforms=ios .

# 4. (Re)generate launcher icons for both platforms from assets/icon/icon.png:
dart run flutter_launcher_icons
```

## Android — build the APK / AAB

**Easiest: Android Studio**
1. Open the project root folder in Android Studio.
2. Let Gradle sync (first run downloads the Android toolchain — needs internet).
3. Build → Flutter → Build APK, or use the top toolbar's run/build actions.

**Command line:**
```bash
flutter build apk --debug          # app-debug.apk — install directly on any device
flutter build apk --release        # app-release.apk
flutter build appbundle --release  # app-release.aab — for Google Play upload
```

Outputs land in `build/app/outputs/flutter-apk/` and
`build/app/outputs/bundle/release/`.

**Before publishing to Google Play**, replace the debug signing config in
`android/app/build.gradle` with your own release keystore:
```bash
keytool -genkey -v -keystore ~/axis-release.keystore -keyalg RSA -keysize 2048 -validity 10000 -alias axis
```
Then follow Flutter's official signing guide:
https://docs.flutter.dev/deployment/android

## iOS — build for iPhone / App Store

Requires a Mac with Xcode + a free or paid Apple Developer account.
```bash
flutter create --platforms=ios .   # if you haven't already
cd ios && pod install && cd ..
open ios/Runner.xcworkspace
```
In Xcode: set your Team under Signing & Capabilities, pick a device or
simulator, hit Run. To publish: Product → Archive → Distribute App.

Full guide: https://docs.flutter.dev/deployment/ios

## Making changes to the game itself
Edit `assets/game/index.html` directly — it's the exact same file used in
the browser version. No Dart changes needed for gameplay tweaks. Then:
```bash
flutter run          # test
flutter build apk    # rebuild
```

## Permissions
Only `VIBRATE` (Android) is requested, for the haptic feedback on swipes —
nothing else. No internet, no storage, no camera/mic. The app truly cannot
phone home.

## Why there's no backend/auth in this build
You confirmed local-only is what you want — coins, gems, achievements,
and leaderboards all persist on-device only, same as the browser version.
If you ever want cross-device sync, cloud leaderboards, or real accounts,
that needs a backend of some kind (Firebase is the fastest path) — happy
to build that layer in a follow-up once you've decided on a provider.
