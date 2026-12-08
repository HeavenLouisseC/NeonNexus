# NEON NEXUS: Billionaire City — Android Signing & Security Guide

**Package ID:** `com.neonnexus.billionairecity`

---

## 1. Signing Tiers Distinguished

| Tier | Purpose | Keystore Location | Committed to Git? |
|---|---|---|---|
| **Debug Signing** | Local development, ADB testing, emulator validation | `%USERPROFILE%\.android\debug.keystore` / `%APPDATA%\Godot\keystores\debug.keystore` | **NEVER** |
| **Local Test Signing** | Testing release-mode optimizations locally without risking production keys | Separate local temporary test keystore outside repo | **NEVER** |
| **Production Release Signing** | Permanent Google Play App Signing upload key / official APK distribution | Secure offline/vaulted user-owned `.keystore` (e.g., outside Git repo + encrypted backup) | **NEVER** |

---

## 2. Security Policy Enforced in This Repository
- `export_presets.cfg` keeps **all** `keystore/debug*` and `keystore/release*` fields strictly empty (`""`).
- No `.keystore`, `.jks`, `.pem`, `.p12`, or signing password files exist anywhere in the repository.
- Build scripts (`tools/export_build.ps1`) never print, log, or echo password values.
- **Current Production Signing Status:** No permanent user-owned production release keystore has been supplied yet. Debug APK signing is active and verified (`apksigner` v2 + v3); production Release APK/AAB signing requires the developer to generate or supply a permanent release keystore locally.

---

## 3. Creating a Permanent Production Release Keystore (One-Time Setup)
Store the keystore **outside** the Git repository (for example, in `%USERPROFILE%\.android\neonnexus-release.keystore`) and back it up securely — losing a production upload key permanently impacts Play Store updates unless reset through Google Play App Signing.

```powershell
keytool -genkeypair -v `
  -keystore "$env:USERPROFILE\.android\neonnexus-release.keystore" `
  -alias neonnexus_upload `
  -keyalg RSA -keysize 2048 -validity 10000
```

Record the alias, store password, and key password in a password manager (never in source files or scripts).

---

## 4. Supplying Production Credentials Safely During Export

### Recommended: Environment Variables (Zero Disk Edits to `export_presets.cfg`)
Godot 4.7 reads release signing credentials directly from environment variables in the current shell session:
```powershell
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH     = "$env:USERPROFILE\.android\neonnexus-release.keystore"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER     = "neonnexus_upload"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "<enter-your-keystore-password>"

.\tools\export_android_release.bat
.\tools\export_android_aab.bat
```
Clear the variable after exporting:
```powershell
Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
```

### Alternative: Local-Only Godot Editor Settings
In Godot Editor -> **Project -> Export -> Android Release APK / AAB -> Keystore**, enter the release path/alias/password locally **without** committing `export_presets.cfg`.

---

## 5. Verifying Signed APK / AAB Outputs

### Verify APK Signature (`apksigner`)
```powershell
& "$env:ANDROID_HOME\build-tools\36.1.0\apksigner.bat" verify --verbose builds\android\debug\NeonNexus-debug.apk
```
Expected result: `Verifies`, `APK Signature Scheme v2: true`, `v3: true`, `Number of signers: 1`.

### Inspect APK Identity, ABIs, Orientation & Permissions (`aapt2`)
```powershell
& "$env:ANDROID_HOME\build-tools\36.1.0\aapt2.exe" dump badging builds\android\debug\NeonNexus-debug.apk
& "$env:ANDROID_HOME\build-tools\36.1.0\aapt2.exe" dump xmltree builds\android\debug\NeonNexus-debug.apk --file AndroidManifest.xml
```
Confirm:
- `package: name='com.neonnexus.billionairecity'`
- `native-code: 'arm64-v8a' 'x86_64'`
- `screenOrientation=13` (`FULL_USER` — Portrait & Landscape)
- Zero unnecessary dangerous permissions (`camera`, `location`, `contacts`, `microphone`, `storage`).

### Verify Signed AAB (`jarsigner`)
```powershell
jarsigner -verify -verbose -certs builds\android\release\NeonNexus-release.aab
```
