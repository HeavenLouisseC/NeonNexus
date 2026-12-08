# Installing NEON NEXUS: Billionaire City on Android (Status & Developer Guide)

## Current Availability in v1.0.0

> [!IMPORTANT]
> **Production Android downloads (`NeonNexus-Android-v1.0.0.apk` and `.aab`) are NOT published in GitHub Release `v1.0.0`.**
>
> Reason:
> 1. A permanent production Android upload keystore has not yet been provisioned. Debug-signed APKs are intentionally withheld from stable player downloads.
> 2. Live Android verification so far has been conducted on the Android 16 (`x86_64`) emulator; physical `arm64-v8a` smartphone testing is still pending.

Once a permanent production upload keystore is configured and physical ARM64 smartphone testing is complete, signed Android builds will be published in a subsequent release.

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
