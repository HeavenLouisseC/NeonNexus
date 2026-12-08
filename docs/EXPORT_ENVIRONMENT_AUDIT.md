# NEON NEXUS: Billionaire City — Export Environment Audit

**Date:** 2026-12-08  
**Audited Branch:** `feat/phase-15-cross-platform-expansion`  
**Audited Commit:** `af2788c` (`feat(platform): unify gameplay progression and Android support`)  
**Preserved User-Owned Working-Tree File:** `scripts/ui/main_menu.gd` (line 333 trailing comma edit — strictly untouched)

---

## 1. Godot Installation
| Property | Verified Value |
|---|---|
| Exact Version | `4.7.2.stable.official.ed1daf0bf` |
| Standard GUI Executable | `Godot_v4.7.2-stable_win64.exe` (`180,858,888 bytes`) |
| Console CLI Executable | `Godot_v4.7.2-stable_win64_console.exe` (`198,152 bytes`, recommended for scripted/CI headless exports) |
| Active Editor Instance | `Godot_v4.7.2-stable_win64` (`PID 24676`, running since `2:45:58 PM`) |
| Renderer Configuration | `gl_compatibility` (both desktop and mobile), `Jolt Physics`, `import_etc2_astc = true`, `window/handheld/orientation = 6` (`sensor`) |
| Project Import Health | Clean; opens and runs headlessly (`GODOT_MCP_RUNTIME=0`) with zero errors |

---

## 2. Export Template Status (`%APPDATA%\Godot\export_templates\4.7.2.stable\`)
| Template File | Installed | Size (Bytes) | Version Match |
|---|---|---|---|
| `version.txt` | Yes | `13` | `4.7.2.stable` (Exact match) |
| `windows_debug_x86_64.exe` | Yes | `103,176,704` | Exact match |
| `windows_debug_x86_64_console.exe` | Yes | `188,928` | Exact match |
| `windows_release_x86_64.exe` | Yes | `109,268,480` | Exact match |
| `windows_release_x86_64_console.exe` | Yes | `188,928` | Exact match |
| `android_debug.apk` | Yes | `127,260,725` | Exact match |
| `android_release.apk` | Yes | `104,803,333` | Exact match |
| **`android_source.zip` (Gradle Build Template)** | **NO (MISSING)** | — | Required for `use_gradle_build=true` & Android App Bundle (`.aab`) |
| `res://android/build/` (Project Gradle Template) | **NO (MISSING)** | — | `.gitignore` already excludes `/android/`; requires installation from official `android_source.zip` |

---

## 3. Windows Export Readiness
| Property | Verified Value |
|---|---|
| Operating System | Windows 11 (`Microsoft Windows NT 10.0.26300.0`), `AMD64` (`x86_64`) |
| Available Disk Space (`C:`) | `111.5 GB` free (`363.8 GB` used) |
| Existing Standalone Build | `builds/windows/NeonNexus.exe` (`109,134,336 B`) + `NeonNexus.pck` (`1,199,940 B`) |
| `rcedit` / `signtool` | Not installed (`export/windows/rcedit = ""`, `export/windows/signtool = ""`); in-window/taskbar icon uses `res://assets/textures/neon_nexus_icon.png` (`256x256` PNG); native `.exe` resource icon embedding (`application/icon`) left blank to avoid export errors when `rcedit` is absent |
| Native Libraries / Plugins | Zero GDExtensions or native DLLs; `addons/godot_mcp_toolkit` autoload (`MCPRuntimeServer`) is self-disabling in exported builds and **must not** be excluded from `exclude_filter` |
| Reproducibility | Reproducible once `export_presets.cfg` is restored/upgraded with clean Debug & Release presets |

---

## 4. Android SDK Status
| Component | Status | Verified Details |
|---|---|---|
| `ANDROID_HOME` & `ANDROID_SDK_ROOT` | Configured | Local Android SDK root present and set in Godot Editor Settings (`export/android/android_sdk_path`) |
| Platforms | Installed | `android-36` (Android 16) |
| Build Tools | Installed | `36.1.0` (`aapt2.exe`, `apksigner.bat`, `zipalign.exe`) |
| Platform Tools / ADB | Installed | Android Debug Bridge `1.0.41` (`Version 36.0.0-13206524`) |
| Command-Line Tools | Installed | `cmdline-tools/latest` |
| Emulator & AVD | Installed | `Medium_Phone_API_36.1` (`android-36.1/google_apis_playstore/x86_64`); zero physical devices attached (`adb devices` empty when emulator stopped) |

---

## 5. JDK Status
| Property | Verified Value |
|---|---|
| Java Runtime / JDK | Oracle JDK `21.0.8` LTS (`build 21.0.8+12-LTS-250`) |
| `JAVA_HOME` | Set to JDK 21 installation directory |
| Godot Editor Setting (`export/android/java_sdk_path`) | Configured to JDK 21 installation directory |
| Gradle Compatibility | Compatible with Godot 4.7.2 Android Gradle Plugin (to be verified directly against `android_source.zip` Gradle wrapper in Stage 2/4) |

---

## 6. Android Template Status
- Non-Gradle APK templates (`android_debug.apk` & `android_release.apk`) matching Godot `4.7.2.stable` are installed and previously verified.
- Official Gradle build template archive (`android_source.zip`) is **not yet installed** in `%APPDATA%\Godot\export_templates\4.7.2.stable\` and `res://android/build/` does not exist yet — this blocks Gradle-based `.aab` export until installed in Stage 2.

---

## 7. Existing Export Presets Audit (`export_presets.cfg`)
**CRITICAL FINDING:** Comparing the working tree against commit `af2788c` revealed that the long-running Godot GUI Editor (`PID 24676`, opened prior to Phase 15) overwrote `export_presets.cfg` in the working tree with stale in-memory data:
- `[preset.0]` (`Windows Desktop`) reverted to broken `exclude_filter="addons/godot_mcp_toolkit/*,tests/*"` (which causes startup autoload failure in exported builds!) and legacy `export_path="build/NeonNexus.exe"`.
- `[preset.1]` reverted to blank default `name="Android"`, `package/unique_name="com.example.$genname"`, `export_path=""`, `architectures/x86_64=false`, `launcher_icons/main_192x192=""`.
- `[preset.2]` (`Android (Release APK)`) and `[preset.3]` (`Android (Release AAB)`) were removed from the working tree copy.
- Godot 4.7.2 also uses `[runnable_presets]` and newer preset keys (`gradle_build/gradle_build_directory`, `gradle_build/android_source_template`, `shader_baker/enabled`).

**Action Required:** Rebuild `export_presets.cfg` using Godot 4.7.2's exact native schema with explicit, cleanly separated presets (`Windows Desktop (Debug)`, `Windows Desktop (Release)`, `Android Debug APK`, `Android Release APK`, `Android Release AAB`) and remind the user to reload/reopen the project in the Godot GUI Editor so stale memory does not overwrite the updated file again.

---

## 8. Signing Status
| Signing Tier | Status | Details |
|---|---|---|
| Debug Signing | **CONFIGURED (LOCAL)** | Standard debug keystore exists in `%USERPROFILE%\.android\debug.keystore` and `%APPDATA%\Godot\keystores\debug.keystore`; referenced via Godot Editor Settings outside Git (`keystore/debug*=""` in `export_presets.cfg`) |
| Existing Debug APK | **PRESENT** | `builds/android/NeonNexus-debug.apk` (`58,202,518 bytes`, `v2+v3` signed) |
| Production Release Signing | **NOT SUPPLIED** | No permanent user-owned release `.keystore` / Play Upload Key exists on disk; release presets keep signing credentials strictly blank so no private keys or passwords are ever committed |

---

## 9. Identified Blockers & Risks
1. **Stale Editor Overwrite of `export_presets.cfg`:** Working tree copy was clobbered by open Godot Editor (`PID 24676`); must restore and upgrade to Godot 4.7.2 format cleanly.
2. **Missing Official `android_source.zip` & `res://android/build/`:** Blocks Gradle builds and Android App Bundle (`.aab`) export until installed from the official Godot `4.7.2-stable` templates archive.
3. **Missing Production Release Keystore:** Prevents production-signed Play Store Release APK/AAB signing (user must generate/supply permanent release credentials locally; debug/unsigned local verification remains possible).
4. **No Physical Android Handset Connected:** Live Android testing is supported on the Android 16 (`Medium_Phone_API_36.1`) emulator; physical ARM64 handset testing remains a post-export user step.
5. **No `rcedit` Installed:** Native Windows `.exe` icon embedding is unavailable unless the user installs `rcedit` and sets `export/windows/rcedit` in Godot Editor Settings (window/taskbar icon already works via `project.godot`).

---

## 10. Recommended Configuration Sequence
1. Safely create feature branch `feat/export-windows-android` from `af2788c` (preserving `scripts/ui/main_menu.gd` untouched).
2. Download and CRC32-verify official `templates/android_source.zip` from Godot `4.7.2-stable` export templates, inspect its Gradle/SDK/JDK requirements, and install official Gradle build template to `res://android/build/` (ignored by `.gitignore`).
3. Configure native Godot 4.7.2 presets in `export_presets.cfg`:
   - `Windows Desktop (Debug)` -> `builds/windows/debug/NeonNexus.exe` (`export_console_wrapper=1`)
   - `Windows Desktop (Release)` -> `builds/windows/release/NeonNexus.exe` (`export_console_wrapper=0`)
   - `Android Debug APK` -> `builds/android/debug/NeonNexus-debug.apk` (`arm64-v8a` + `x86_64`, non-Gradle fast APK)
   - `Android Release APK` -> `builds/android/release/NeonNexus-release.apk` (`arm64-v8a` + `x86_64`, signing credentials blank)
   - `Android Release AAB` -> `builds/android/release/NeonNexus-release.aab` (`use_gradle_build=true`, `export_format=1`, `arm64-v8a` + `x86_64`, signing credentials blank)
4. Create repeatable export scripts (`tools/export_build.ps1` + `.bat` entrypoints) with executable validation, preset checks, non-destructive directory creation, and strict exit codes.
5. Export and verify Windows Debug, Windows Release (standalone launch from `builds/windows/release/`), Android Debug APK (`apksigner`, `aapt2`, live Android 16 emulator), and Android AAB (Gradle validation), plus full PCK/APK resource inclusion audit and complete user documentation.
