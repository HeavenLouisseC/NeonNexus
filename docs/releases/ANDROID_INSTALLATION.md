# Installing NEON NEXUS: Billionaire City on Android (Status & Developer Guide)

## Current Availability in v1.0.0

> [!IMPORTANT]
> **`NeonNexus-Android-Debug-v1.0.0.apk` is included in GitHub Release `v1.0.0` strictly as a Development / Testing Build (debug-signed).**
>
> - **Signed With:** Local Android Debug certificate (`CN=Android Debug`, `apksigner` v2 & v3 verified).
> - **Not Production-Signed:** Production-signed Google Play APK and AAB packages are **not yet published** in `v1.0.0` pending a permanent production upload keystore.
> - **Testing Scope:** Live Android runtime verification was performed on the Android 16 (`x86_64`) emulator; physical `arm64-v8a` smartphone testing is still pending.

---

## Installing the Debug APK on an Android Device or Emulator

1. **Download `NeonNexus-Android-Debug-v1.0.0.apk`** (and `SHA256SUMS.txt`) from the [GitHub Releases](https://github.com/HeavenLouisseC/NeonNexus/releases) page.
2. **(Optional) Verify SHA-256 Checksum** against `SHA256SUMS.txt`.
3. **Install via ADB (Recommended for Emulator / USB Test Devices):**
   ```cmd
   adb install -r NeonNexus-Android-Debug-v1.0.0.apk
   ```
   Or copy the `.apk` to your Android device, enable **Install unknown apps** for your file manager/browser, and tap the file to install.
4. Launch **NEON NEXUS: Billionaire City** from your app drawer.

> [!NOTE]
> Because this is a debug-signed development build, uninstall it before installing a future production-signed release (Android does not allow in-place upgrades across different signing certificates).

---

## Target Android Device Requirements

| Component | Requirement |
|---|---|
| Android Version | Android 7.0 Nougat (API `24`) or newer (targeting Android 16 / API `36`) |
| CPU Architecture | 64-bit `arm64-v8a` (smartphones/tablets) or `x86_64` (emulators/Chromebooks) |
| Graphics | OpenGL ES 3.0 (`GL Compatibility`, ETC2/ASTC textures) |
| Orientation | Full Portrait and Landscape support (`FULL_USER`) |
| Permissions | Zero runtime permissions required (works fully offline; saves locally in app private storage) |

---

## For Developers & Testers: Building a Local Debug APK

If you are building from source for local Android Emulator or USB test-device QA:

1. Ensure Godot `4.7.2-stable`, matching `4.7.2.stable` Android export templates, OpenJDK `21` (or `17`), and Android SDK (`platforms/android-36`, `build-tools/36.1.0`, `platform-tools`) are configured per [docs/ANDROID_EXPORT_GUIDE.md](../ANDROID_EXPORT_GUIDE.md).
2. Export the debug-signed APK from the repository root:
   ```cmd
   tools\export_android_debug.bat
   ```
   Output: `builds/android/debug/NeonNexus-debug.apk`.
3. Install onto a running Android emulator or USB-debugging-enabled test device:
   ```cmd
   adb install -r builds\android\debug\NeonNexus-debug.apk
   ```
4. Launch **NEON NEXUS: Billionaire City** from the app drawer.

> [!NOTE]
> Debug APKs are signed with a local machine debug certificate and must **never** be distributed to end users or uploaded to Google Play. See [docs/ANDROID_SIGNING_GUIDE.md](../ANDROID_SIGNING_GUIDE.md) for production release signing instructions.

---

## Touchscreen Controls Quick Reference

| Action | Gesture / Control |
|---|---|
| Pan Camera | 1-Finger Drag |
| Zoom In / Out | 2-Finger Pinch / Spread |
| Orbit / Reset Camera | 2-Finger Twist or `Rot L` / `Rot R` / `Reset` buttons |
| Select Plot / Building | Single Tap (tap empty area to deselect) |
| Construct Building | Pick building in **Build** -> Tap owned plot to preview -> Tap **Confirm Build** |
| Back / Close Drawer | Close button or Android Back gesture |
