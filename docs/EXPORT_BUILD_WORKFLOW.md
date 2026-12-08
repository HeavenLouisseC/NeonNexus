# NEON NEXUS: Billionaire City — Repeatable Export & Build Workflow

**Engine:** Godot `4.7.2-stable` (`GL Compatibility`)  
**Unified Export Script:** `tools/export_build.ps1`  
**Preset Definitions:** `export_presets.cfg`

---

## 1. Quick-Reference Export Commands

All commands run from the repository root and automatically set `GODOT_MCP_RUNTIME=0`, validate the Godot executable and preset name, create target directories without deleting prior builds, verify non-zero output files, and return a non-zero exit code on any error.

### Batch Wrappers (One-Command Builds)
| Target | Command | Output File(s) | Signing Tier |
|---|---|---|---|
| Windows Debug | `tools\export_windows_debug.bat` | `builds/windows/debug/NeonNexus.exe` + `.pck` + `.console.exe` | Unsigned |
| Windows Release | `tools\export_windows_release.bat` | `builds/windows/release/NeonNexus.exe` + `.pck` | Unsigned |
| Android Debug APK | `tools\export_android_debug.bat` | `builds/android/debug/NeonNexus-debug.apk` | Local Debug Keystore |
| Android Release APK | `tools\export_android_release.bat` | `builds/android/release/NeonNexus-release.apk` | Production Release Keystore (via env vars) |
| Android Release AAB | `tools\export_android_aab.bat` | `builds/android/release/NeonNexus-release.aab` | Production Release Keystore (via env vars + Gradle) |

### Direct PowerShell Invocation
```powershell
.\tools\export_build.ps1 -Target windows_debug
.\tools\export_build.ps1 -Target windows_release
.\tools\export_build.ps1 -Target android_debug
.\tools\export_build.ps1 -Target android_release
.\tools\export_build.ps1 -Target android_aab
```

### Direct Godot 4.7.2 CLI Commands
```powershell
$env:GODOT_MCP_RUNTIME = "0"

# Windows Debug
godot --headless --path . --export-debug "Windows Desktop (Debug)" "builds/windows/debug/NeonNexus.exe"

# Windows Release
godot --headless --path . --export-release "Windows Desktop (Release)" "builds/windows/release/NeonNexus.exe"

# Android Debug APK
godot --headless --path . --export-debug "Android Debug APK" "builds/android/debug/NeonNexus-debug.apk"

# Android Release APK (with production keystore env vars set)
godot --headless --path . --export-release "Android Release APK" "builds/android/release/NeonNexus-release.apk"

# Android Release AAB (requires res://android/build/ Gradle template + production keystore env vars)
godot --headless --path . --export-release "Android Release AAB" "builds/android/release/NeonNexus-release.aab"
```

---

## 2. Custom Godot Binary Resolution
`tools/export_build.ps1` locates Godot `4.7.2-stable` in this order:
1. Explicit `-GodotExe <path>` argument.
2. `GODOT_EXE` environment variable.
3. `godot4`, `godot`, or `Godot_v4.7.2-stable_win64_console.exe` on `PATH`.
4. Standard user install locations (`%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\...` or `%ProgramFiles%\Godot\...`).

---

## 3. Build Output Directory Structure (Git-Ignored)
`/builds/` and `/android/` are listed in `.gitignore` so compiled binaries and generated Gradle build templates are never committed:

```text
builds/
  windows/
    debug/
      NeonNexus.exe
      NeonNexus.console.exe
      NeonNexus.pck
    release/
      NeonNexus.exe
      NeonNexus.pck
  android/
    debug/
      NeonNexus-debug.apk
      NeonNexus-debug.apk.idsig
    release/
      NeonNexus-release.apk   (when exported with production keystore)
      NeonNexus-release.aab   (when exported with production keystore)
```

---

## 4. Safety & Important Editor Note
- **Fail-Fast Release Signing Guard:** `tools/export_build.ps1` refuses to run `android_release` or `android_aab` when `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, and `_PASSWORD` are unset (unless `-UseLocalPresetKeystore` is explicitly passed), preventing unsigned partial release APKs from being written on disk.
- **Clean Gradle CLI Exit:** For Gradle AAB builds (`android_aab`), `tools/export_build.ps1` automatically adds `-Dorg.gradle.daemon=false` to `GRADLE_OPTS` so background Gradle daemons do not hold CLI stdout open after export completes.
- **Never delete previous working builds automatically:** Scripts overwrite only the specific target path requested and preserve existing directories.
- **Keep Godot Editor in Sync:** If Godot Editor GUI was left open while `export_presets.cfg` changed on disk (e.g., after `git pull` or branch switch), close and reopen the project in Godot Editor before opening **Project -> Export** so stale in-memory presets do not overwrite `export_presets.cfg`.
- **Production Secrets Isolation:** Never edit signing passwords into `export_presets.cfg`. Always pass `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` in your local shell session (see [ANDROID_SIGNING_GUIDE.md](ANDROID_SIGNING_GUIDE.md)).
