# NEON NEXUS: Billionaire City — Android Export & Release Engineering (Phase 15)

**Date:** 2026-12-08  
**Branch:** `feat/phase-15-cross-platform-expansion`  
**Engine:** Godot `4.7.2-stable` (GL Compatibility / OpenGL ES 3.0)  
**Export Presets File:** `export_presets.cfg`

---

## 1. Verified Android Toolchain & Templates

| Component | Status | Verified Details |
|---|---|---|
| JDK | **VERIFIED** | JDK 21 (`JAVA_HOME` + Godot `export/android/java_sdk_path` configured outside repo) |
| Android SDK | **VERIFIED** | `platforms/android-36`, `build-tools/36.1.0` (`aapt2`, `apksigner`), `platform-tools/adb`, `cmdline-tools/latest` |
| Godot 4.7.2 Export Templates | **INSTALLED & CRC32-VERIFIED** | `android_debug.apk` (`127,260,725 B`, CRC `15daa951`) and `android_release.apk` (`104,803,333 B`, CRC `da68e8d4`) extracted from official `Godot_v4.7.2-stable_export_templates.tpz` |
| VRAM Texture Compression | **ENABLED** | `rendering/textures/vram_compression/import_etc2_astc = true` in `project.godot` |
| Orientation Configuration | **ENABLED (DUAL)** | `display/window/handheld/orientation = 6` (`sensor`) → exports Android `screenOrientation = 13` (`FULL_USER`), supporting both Portrait and Landscape dynamically |
| App Icon & Boot Splash | **CONFIGURED** | `res://assets/textures/neon_nexus_icon.png` (`256x256` PNG) + dark neon splash `Color(0.05, 0.07, 0.13, 1)` |
| Signing Keys Security | **ZERO SECRETS IN REPO** | All `keystore/*` paths, usernames, and passwords in `export_presets.cfg` are blank; debug builds use local developer keystore outside Git; production release signing requires supplying a private release keystore at release time |

---

## 2. Configured Export Presets (`export_presets.cfg`)

| Preset Index | Name | Output Path (Git-ignored `/builds/`) | Format & ABIs | Signing Status |
|---|---|---|---|---|
| `[preset.0]` | `Windows Desktop` | `builds/windows/NeonNexus.exe` | Windows x86_64 `.exe` + `.pck` | Unsigned dev/release desktop build (**EXPORTED & VERIFIED**) |
| `[preset.1]` | `Android (Debug APK)` | `builds/android/NeonNexus-debug.apk` | APK (`arm64-v8a`, `x86_64`) | Debug-signed via `apksigner` v2+v3 (**EXPORTED & EMULATOR-VERIFIED**) |
| `[preset.2]` | `Android (Release APK)` | `builds/android/NeonNexus-release.apk` | APK (`arm64-v8a`) | Production release keystore intentionally omitted from Git (configuration ready; not production-signed) |
| `[preset.3]` | `Android (Release AAB)` | `builds/android/NeonNexus-release.aab` | Gradle AAB (`arm64-v8a`, `minSdk 24`, `targetSdk 35`) | Production release keystore intentionally omitted from Git (configuration ready; requires Gradle template + private upload key for Google Play submission) |

### Package & Permission Manifest Verification (`aapt2 dump badging` & `apksigner verify`)
- **Package ID:** `com.neonnexus.billionairecity`
- **Version:** `versionCode=1`, `versionName=1.0.0`
- **SDK Levels:** `minSdkVersion=24` (Android 7.0+), `targetSdkVersion=36` (built against Android SDK 36.1.0)
- **Supported Screens:** `small`, `normal`, `large`, `xlarge`
- **Native ABIs:** `arm64-v8a`, `x86_64`
- **Permissions:** **Minimal / Zero runtime dangerous permissions** (no internet, camera, microphone, location, contacts, or external storage permissions declared)
- **APK Output:** `builds/android/NeonNexus-debug.apk` (`58,202,518 bytes` / `55.5 MB`), `apksigner verify` **PASSED** (`APK Signature Scheme v2 = true`, `v3 = true`, `Number of signers: 1`).

---

## 3. Live Android 16 Emulator Launch & Lifecycle Verification

**Target Device:** Android Emulator AVD `Medium_Phone_API_36.1` (`sdk_gphone64_x86_64`, Android 16 / API 36, `1080x2400` physical display, OpenGL ES 3.0 via `gfxstream`).  
**Physical Android Device Disclosure:** No physical Android smartphone was attached (`adb devices` showed emulator only); all on-device evidence below is strictly from the Android 16 x86_64 emulator.

### Defects Caught & Fixed During Live Android Emulator Testing
1. **Native `AudioTrack` `SIGSEGV` (`SEGV_ACCERR`) Fixed:** On first launch on Android 16, `AudioStreamWAV` looping playback (`loop_end = total_samples`) caused Android's 48 kHz resampler to read across a 4 KB guard page boundary (`0x...c000`). Fixed in `scripts/core/procedural_audio.gd` by appending 16 silent trailing samples to every procedural WAV and setting `loop_end = valid_samples - 8`, plus deferring lightweight mobile music/ambient loops in `scripts/core/audio_manager.gd`.
2. **Manifest Orientation Lock Fixed:** Initial `window/handheld/orientation = 4` exported as Android `screenOrientation = 11` (`USER_LANDSCAPE`). Corrected to `6` (`sensor`), which exported `screenOrientation = 13` (`FULL_USER`) and enabled full live Portrait (`1080x2400`) and Landscape (`2400x1080`) switching.

### Post-Fix Android 16 Emulator Test Log
| Step | Result | Observed Evidence |
|---|---|---|
| APK Install (`adb install -r`) | **PASS** | `Success` (`4,909 ms`, `INSTALL_EXIT=0`) |
| Cold Launch (Portrait `1080x2400`) | **PASS** | `OpenGL ES 3.0`, `OnGodotMainLoopStarted`, `PID=9392` alive with zero crashes; Portrait Main Menu rendered cleanly over live 3D skyline |
| Tap `New Empire` -> Gameplay | **PASS** | Loaded `GameMain` (`PID=9392`), Portrait 2-Row Top HUD + Touch Camera controls + Quick-Start + Scrollable Bottom Dock visible and responsive |
| Touch Tap Select Plot | **PASS** | Tapping `BUILD HERE` plot opened Full-Width Bottom-Sheet Inspector (`Owned Plot — Ready!`) cleanly below the 3D parcel |
| Save Empire on Android | **PASS** | Tapped `Save` button; emerald `"Game Saved"` toast appeared; verified `/data/data/com.neonnexus.billionairecity/files/saves/empire_save.json` (`3,041 bytes`, zero leftover `.tmp`) |
| Live Portrait → Landscape Rotation (`2400x1080`) | **PASS** | Reflowed dynamically into full single-row Landscape TopBar, Right-Side Inspector, bottom-left Quick-Start, and centered 9-tab BottomDock |
| Background (`KEYCODE_HOME`) & Resume | **PASS** | App backgrounded and resumed cleanly (`PID_AFTER_RESUME=9392` intact, zero crashes) |
| Force-Close & Cold Relaunch | **PASS** | `am force-stop` followed by cold launch booted cleanly (`PID_AFTER_RELAUNCH=9655`, zero crashes) with persisted `empire_save.json` intact in app storage |

---

## 4. Remaining Production Release Requirements (Google Play & Future iOS)

1. **Production Release Signing (Android):** Supply a private release `.keystore` / Play App Signing upload key locally (never committed to Git) and run `--export-release "Android (Release AAB)"` after installing Android Gradle build templates (`android_source.zip` / `android/build`).
2. **Physical Android Hardware Validation:** Profile FPS, thermals, touch ergonomics, and notch/cutout safe areas across at least one low-end and one mid-range physical ARM64 Android phone (Adreno & Mali GPUs).
3. **Future iOS Support (Roadmap):** The unified `PlatformManager` architecture already includes `is_ios()` capability routing, sensor orientation, safe-area inset translation, touch controls, and GL Compatibility rendering. Producing an iOS `.ipa` / App Store build requires macOS + Xcode + Apple Developer signing credentials and iOS export templates (out of scope for this Windows-hosted milestone).
