# NEON NEXUS: Billionaire City — Android Export Guide (APK & AAB)

**Engine:** Godot `4.7.2-stable` (`GL Compatibility` / OpenGL ES 3.0)  
**Target Formats:** Android Debug APK, Android Release APK, Android Release App Bundle (AAB)  
**Package ID:** `com.neonnexus.billionairecity`  
**Supported Orientations:** Portrait & Landscape (`android:screenOrientation="fullUser"`)  
**Supported ABIs:** `arm64-v8a` (modern physical devices) + `x86_64` (modern emulators & Chromebooks)

---

## 1. Required Software & Verified Versions

| Component | Required / Recommended | Verified Environment |
|---|---|---|
| Godot Engine | `4.7.2-stable` | `4.7.2.stable.official.ed1daf0bf` |
| Godot Export Templates | Exact match `4.7.2.stable` | `android_debug.apk`, `android_release.apk`, `android_source.zip` |
| Java Development Kit (JDK) | JDK `17` or `21` LTS | OpenJDK `21.0.8` LTS (`javaVersion = 17` target) |
| Android SDK Platform | API `36` (Android 16) | `platforms/android-36` |
| Android Build Tools | `36.1.0` | `build-tools/36.1.0` (`apksigner`, `aapt2`, `zipalign`) |
| Android Platform Tools | Latest | `platform-tools` (`adb 1.0.41 / 36.0.0`) |
| Android Command-Line Tools | Latest | `cmdline-tools/latest` (`sdkmanager`) |
| Gradle / AGP (AAB only) | Bundled by Godot `android_source.zip` | Gradle `8.11.1`, AGP `8.6.1`, Kotlin `2.1.21` |

> [!IMPORTANT]
> Never mix export template versions with a different Godot binary. All templates under `%APPDATA%\Godot\export_templates\4.7.2.stable\` must match `version.txt = 4.7.2.stable`.

---

## 2. Installing Godot Export Templates & Android Gradle Build Template

### A. Official Godot `4.7.2-stable` Export Templates
1. In the Godot Editor, open **Editor -> Manage Export Templates...**.
2. Click **Download and Install** for `4.7.2.stable` (or download the official `.tpz` archive from [godotengine.org](https://godotengine.org/download) and click **Install from File**).
3. Verify the template folder `%APPDATA%\Godot\export_templates\4.7.2.stable\` contains:
   - `version.txt` (`4.7.2.stable`)
   - `android_debug.apk`
   - `android_release.apk`
   - `android_source.zip` (required for Gradle / AAB builds)

### B. Installing the Android Gradle Build Template (`res://android/build/`)
Required **only** for Gradle-based exports (`Android Release AAB`). Non-Gradle APK exports (`Android Debug APK`, `Android Release APK`) use the prebuilt `android_debug.apk` / `android_release.apk` templates directly.

1. In the Godot Editor, choose **Project -> Install Android Build Template...** and confirm installation.
2. Godot extracts `android_source.zip` into `<project-root>/android/build/` and writes:
   - `android/.build_version` (`4.7.2.stable`)
   - `android/.gdignore` (keeps Gradle files out of Godot resource scanning)
3. `/android/` is listed in `.gitignore` so the extracted template and Gradle build intermediates are never committed to Git.

---

## 3. Configuring Godot Editor Settings (One-Time Machine Setup)

Open **Editor -> Editor Settings -> Export -> Android**:

| Setting | Recommended Value (Windows) |
|---|---|
| **Java SDK Path** | `C:\Program Files\Java\jdk-21` (or your JDK 17/21 install root) |
| **Android SDK Path** | `%LOCALAPPDATA%\Android\Sdk` |
| **Debug Keystore** | `%USERPROFILE%\.android\debug.keystore` (or `%APPDATA%\Godot\keystores\debug.keystore`) |
| **Debug Keystore User** | `androiddebugkey` |
| **Debug Keystore Pass** | `android` |

Ensure Android SDK licenses are accepted if setting up a fresh machine:
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat" --licenses
```

---

## 4. Configured Android Export Presets (`export_presets.cfg`)

All three Android presets share consistent metadata, orientation, rendering, and resource filtering rules:

- **Application Name:** `NEON NEXUS: Billionaire City`
- **Package Unique Name:** `com.neonnexus.billionairecity`
- **Version:** `version/code = 1`, `version/name = "1.0.0"`
- **App Category:** `Game` (`package/app_category = 2`)
- **Architectures:** `arm64-v8a = true`, `x86_64 = true` (`armeabi-v7a = false`, `x86 = false`)
- **Texture Compression:** `texture_format/etc2_astc = true`, `texture_format/s3tc_bptc = false`
- **Launcher Icon:** `res://assets/textures/neon_nexus_icon.png`
- **Screen Support:** Small, Normal, Large, XLarge all enabled; Portrait + Landscape preserved (`project.godot` `display/window/handheld/orientation = 6` -> `android:screenOrientation="fullUser"`).
- **Permissions:** Zero unnecessary permissions requested (`INTERNET`, storage, camera, location, etc. are all disabled).
- **Exclude Filter:** `tests/*,tools/*,docs/*,assets/blender_sources/*,ROADMAP.md,DEVELOPMENT_LOG.md,README.md,PHASE_*.md,.mcp.json` (never excludes `addons/godot_mcp_toolkit/*` because `MCPRuntimeServer` is an export-safe registered autoload).
- **Signing Security:** All `keystore/*` fields in `export_presets.cfg` are intentionally blank (`""`). Never commit keystore files or passwords.

| Preset Name | Format | Gradle Build | Output Path | Signing |
|---|---|---|---|---|
| `Android Debug APK` | APK (`export_format=0`) | `false` | `builds/android/debug/NeonNexus-debug.apk` | Local debug keystore |
| `Android Release APK` | APK (`export_format=0`) | `false` | `builds/android/release/NeonNexus-release.apk` | Production release keystore via env vars |
| `Android Release AAB` | AAB (`export_format=1`) | `true` (`minSdk 24`, `targetSdk 36`) | `builds/android/release/NeonNexus-release.aab` | Production release keystore via env vars |

---

## 5. How to Export

### Option A: One-Command Project Scripts (Recommended)
Run from the repository root:

```cmd
:: Debug APK (signed with local debug keystore — ready for emulator & local testing)
tools\export_android_debug.bat

:: Release APK (requires production keystore env vars — see docs/ANDROID_SIGNING_GUIDE.md)
tools\export_android_release.bat

:: Release AAB for Google Play (requires res://android/build/ + production keystore env vars)
tools\export_android_aab.bat
```

For production release builds, supply credentials in your local shell session before running the release script (never commit them):

```powershell
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH     = "<path-to-your-release-keystore.jks>"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER     = "<your-key-alias>"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "<your-keystore-password>"

.\tools\export_build.ps1 -Target android_release
.\tools\export_build.ps1 -Target android_aab
```

### Option B: Direct Godot 4.7.2 CLI Commands
```powershell
$env:GODOT_MCP_RUNTIME = "0"

# Android Debug APK
godot --headless --path . --export-debug "Android Debug APK" "builds/android/debug/NeonNexus-debug.apk"

# Android Release APK (with GODOT_ANDROID_KEYSTORE_RELEASE_* env vars set)
godot --headless --path . --export-release "Android Release APK" "builds/android/release/NeonNexus-release.apk"

# Android Release AAB (with GRADLE_OPTS="-Dorg.gradle.daemon=false" and release env vars set)
$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"
godot --headless --path . --export-release "Android Release AAB" "builds/android/release/NeonNexus-release.aab"
```

### Option C: Godot Editor GUI
1. Open the project in Godot `4.7.2-stable`.
2. Go to **Project -> Export...**.
3. Select `Android Debug APK`, `Android Release APK`, or `Android Release AAB`.
4. Click **Export Project...** (uncheck **Export With Debug** for Release builds).

> [!WARNING]
> If the Godot Editor GUI was left open while `export_presets.cfg` was updated on disk (for example via Git or CLI), close and reopen the project in Godot Editor before opening **Project -> Export...** so stale in-memory presets do not overwrite `export_presets.cfg`.

---

## 6. Verifying Exported APK & AAB Artifacts

### Verify APK Signature (`apksigner`)
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.1.0\apksigner.bat" verify --verbose --print-certs "builds\android\debug\NeonNexus-debug.apk"
```
Expected result: `Verifies`, `Verified using v2 scheme (APK Signature Scheme v2): true`, `Verified using v3 scheme (APK Signature Scheme v3): true`.

### Verify APK Manifest, ABIs, Orientation & Permissions (`aapt2`)
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.1.0\aapt2.exe" dump badging "builds\android\debug\NeonNexus-debug.apk"
```
Verify:
- `package: name='com.neonnexus.billionairecity' versionCode='1' versionName='1.0.0'`
- `sdkVersion:'24'`, `targetSdkVersion:'36'`
- `native-code: 'arm64-v8a' 'x86_64'`
- `supports-screens: 'small' 'normal' 'large' 'xlarge'`
- Zero unwanted `uses-permission:` entries.

### Verify Production Release AAB Signature (`jarsigner`)
```powershell
& "$env:JAVA_HOME\bin\jarsigner.exe" -verify -verbose -certs "builds\android\release\NeonNexus-release.aab"
```
Expected result for a production-signed release AAB: `jar verified.` with your release certificate DN (note: debug-mode Gradle AAB pipeline builds run via `--export-debug` are intentionally unsigned by AGP `bundleStandardDebug`).

---

## 7. Installing & Testing on an Android Emulator or Device

```powershell
# List connected emulators/devices
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices

# Install Debug APK
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r "builds\android\debug\NeonNexus-debug.apk"

# Launch app
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" shell am start -n com.neonnexus.billionairecity/com.godot.game.GodotAppLauncher

# Inspect Godot runtime logs
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" logcat -d | Select-String "godot|AndroidRuntime|FATAL"
```

Verified on **Android 16 (API 36) Emulator (`Medium_Phone_API_36.1`, `1080x2400` / `2400x1080`)**:
- Clean install (`INSTALL_EXIT=0`), launch into Main Menu, `New Empire` start, tap selection, Portrait <-> Landscape rotation, background/resume, cold force-close/relaunch, `files/saves/empire_save.json` (`3,041 B`) persistence, and `0` fatal/runtime logcat errors.

---

## 8. Troubleshooting

| Issue | Cause | Fix |
|---|---|---|
| `[Code Signing]: 'apksigner' returned with error #1` with `java.io.IOException: The filename, directory name, or volume label syntax is incorrect` at `WinNTFileSystem.canonicalize0`. | Output APK/AAB filename contains an illegal Windows character such as a colon (`:`), e.g. `NEON NEXUS: Billionaire City.apk` auto-suggested from the project display name when exporting from a stale/new GUI preset. | Use a Windows-safe filename without colons or special characters (e.g. `builds/android/debug/NeonNexus-debug.apk`) and reopen the project in Godot Editor if `export_presets.cfg` was updated externally. |
| `Could not find release keystore, unable to export.` | Production signing env vars not set (expected safeguard). | Generate/configure your release keystore per [ANDROID_SIGNING_GUIDE.md](ANDROID_SIGNING_GUIDE.md) and export `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD`. |
| `"Compress Native Libraries" is only valid when "Use Gradle Build" is enabled.` | `gradle_build/compress_native_libraries=true` on a non-Gradle APK preset. | Keep `compress_native_libraries=false` on non-Gradle presets (`Android Debug APK`, `Android Release APK`); enabled only on `Android Release AAB`. |
| CLI Gradle AAB export finishes `[ DONE ] export` then waits indefinitely. | Background Gradle daemon keeps child stdout handle open on Windows. | Pass `$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"` (handled automatically by `tools/export_build.ps1`), or run `android\build\gradlew.bat --stop`. |
| First Gradle build downloads slowly over Java wrapper. | Gradle `8.11.1` distribution (`~137 MB`) + Maven dependencies download once on first build. | Allow the first build to populate `%USERPROFILE%\.gradle\`; subsequent AAB builds reuse the local cache. |
| Preset settings revert after opening Godot Editor. | Stale Godot Editor session held old `export_presets.cfg` in memory. | Close and reopen the project in Godot Editor after any external change to `export_presets.cfg`. |

---

## 9. Known Limitations
- **Physical ARM64 Device Testing:** Not yet performed; all live Android runtime verification so far used the Android 16 (`x86_64`) emulator. Test the `arm64-v8a` slice on physical smartphones before public Google Play rollout.
- **Production Release Signing:** No permanent production upload keystore is stored in this repository. Production-signed Release APK and Release AAB exports remain blocked only on user-supplied release signing credentials (see [ANDROID_SIGNING_GUIDE.md](ANDROID_SIGNING_GUIDE.md)).
- **Android Build Template Cache:** `res://android/build/` is git-ignored; on a fresh clone, run **Project -> Install Android Build Template...** once before exporting an AAB.
