# Getting Axis onto your iPhone — no Mac, no paid Developer account

This is the shortest real path from "Flutter project on Windows" to "app icon
on your iPhone's home screen," given no Mac and no paid Apple Developer
account. It uses:

- **GitHub Actions** — a free cloud Mac that compiles the app for you (you
  never touch Xcode).
- **A free Apple ID** — Apple's absolute minimum requirement to run *any*
  code on an iPhone. Takes 2 minutes at [appleid.apple.com](https://appleid.apple.com)
  if you don't already have one (your everyday Apple ID works fine too).
- **AltStore/AltServer** — a Windows app that signs the compiled app with
  your free Apple ID and installs it over USB, the closest thing iOS has to
  "install an APK."

Total one-time setup: ~20 minutes. After that, updates are just re-running
step 2 and re-installing over USB.

---

## Step 1 — Push this project to GitHub

You need a free [github.com](https://github.com) account if you don't have
one.

1. Create a new **empty** repository on GitHub (no README/license — this
   project already has one), e.g. `axis-runner`.
2. In this project folder, run:
   ```bash
   git remote add origin https://github.com/<your-username>/axis-runner.git
   git push -u origin main
   ```
   (The project is already committed locally — this just uploads it.)

## Step 2 — Let GitHub's cloud Mac build the app

The push in step 1 automatically triggers `.github/workflows/ios-build.yml`.

1. On GitHub, open your repo → **Actions** tab.
2. Click into the running (or latest completed) **"iOS Build & IPA"** workflow.
3. Wait for the **"Unsigned build sanity check"** job to finish (green
   checkmark, a few minutes).
4. Scroll to the bottom of that job's page → **Artifacts** → download
   **`axis-unsigned-ipa`**. Unzip it — you'll get `axis-unsigned.ipa`.

This `.ipa` is unsigned on purpose — AltServer signs it in step 4 using your
own Apple ID, which is what makes it installable without a paid account.

## Step 3 — Install AltServer + AltStore

1. Download AltServer for Windows from **[altstore.io](https://altstore.io)**
   and install it.
2. Install **iCloud for Windows** if you don't already have it (AltServer
   needs its drivers for the USB connection) — the AltStore site links to it.
3. Plug your iPhone into your PC with a cable, and tap **Trust This Computer**
   on the phone if prompted.
4. Right-click the AltServer icon in the Windows system tray → **Install AltStore** → pick your iPhone. Enter your Apple ID and password when asked
   (this is the same free Apple ID from your phone — AltServer talks to
   Apple's free developer signing service directly, no website signup needed
   beyond the Apple ID itself).
5. On your iPhone: **Settings → General → VPN & Device Management** → trust
   your Apple ID's developer profile.

## Step 4 — Sideload Axis itself

1. Right-click the AltServer tray icon again → **Install IPA** → select the
   `axis-unsigned.ipa` from step 2 → choose your iPhone.
2. It installs directly, same as AltStore did — no App Store, no TestFlight.
3. First launch: **Settings → General → VPN & Device Management** → trust
   the profile again if iOS asks (only needed once per install).

You now have Axis on your home screen, launchable like any other app.

## The one catch: 7-day expiry

Apple limits apps signed with a **free** Apple ID to running for **7 days**
before they need re-signing — this is an Apple restriction on free accounts,
not something AltStore or I can lift. Refreshing is painless:

- Keep AltServer running on your PC and connect your iPhone to the **same
  Wi-Fi network** occasionally — AltStore refreshes Axis automatically in
  the background before it expires.
- Or just redo step 4 (Install IPA again) any time.

If this 7-day cycle becomes annoying, the only permanent fix is Apple's paid
Developer Program ($99/year), which gets you a 1-year-valid signature via
TestFlight or Ad Hoc distribution — that's the `signed-archive` job already
built into the same workflow (`ios/BUILD_INSTRUCTIONS.md` covers it) for
whenever you're ready for that.
