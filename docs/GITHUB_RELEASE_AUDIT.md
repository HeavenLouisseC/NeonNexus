# NEON NEXUS: Billionaire City — GitHub Release Audit (Stage 1)

**Audit Date:** 2026-12-08  
**Project:** NEON NEXUS: Billionaire City  
**Engine:** Godot `4.7.2.stable.official.ed1daf0bf` (`GL Compatibility`)  
**Stage:** Stage 1 — Read-Only Repository, GitHub, License & Build Environment Audit

---

## 1. Git Repository State

| Field | Verified Value |
|---|---|
| Current Branch | `main` (`main...origin/main`) |
| Current HEAD | `b116982` (`Merge pull request #3 from HeavenLouisseC/feat/export-windows-android`) |
| Historical Preserved Branches | `feat/phase-12-blender-asset-pipeline` (`c0b7554`), `feat/phase-13-city-expansion` (`347485d`), `feat/phase-14-performance-optimization` (`ea1884f`), `feat/phase-15-gameplay-progression` (`2ae1f3f`), `feat/phase-15-cross-platform-expansion` (`af2788c`), `feat/export-windows-android` (`e3e30d2`) |
| Existing Git Tags | None (`0` tags) |
| Remote | `origin -> https://github.com/HeavenLouisseC/NeonNexus.git` |
| Git LFS | Installed; no LFS-tracked binary blobs pending |
| `.gitattributes` | `* text=auto eol=lf` |
| `.gitignore` | Ignores `.godot/`, `/android/`, `/build/`, `/builds/`, `*.blend1/2/@` (note: `/release/` is not yet ignored and must be added before staging `release/`) |
| Uncommitted Working-Tree Files | `scripts/ui/main_menu.gd` (user-owned line 333 edit — **must preserve untouched**); `project.godot` (Godot 4.7 editor stripped 2 default `[input_devices]` lines on reopen — preserve untouched) |

---

## 2. GitHub Repository & Actions Audit

| Field | Verified Value |
|---|---|
| GitHub CLI (`gh`) | Installed (`gh version 2.103.3`) |
| Authentication | Authenticated (active account: `HeavenLouisseC`; tokens omitted) |
| Repository | `HeavenLouisseC/NeonNexus` |
| URL | `https://github.com/HeavenLouisseC/NeonNexus` |
| Visibility | **`PRIVATE`** (`isPrivate: true`) |
| Default Branch | `main` |
| Viewer Permission | `ADMIN` (authorized to publish releases after user confirmation) |
| Existing Releases | None (`0` releases) |
| GitHub Actions | Enabled (`allowed_actions: all`, `sha_pinning_required: false`) |
| Existing Workflows | None (`.github/` directory does not yet exist) |
| Configured Repo Secrets | None (`0` secrets — no Android signing secrets in CI) |

> [!IMPORTANT]
> The repository is currently **`PRIVATE`**. Publishing a release on a private repository keeps downloads private to repository collaborators unless the owner explicitly authorizes changing visibility. Visibility must **never** be changed automatically.

---

## 3. Project Configuration & Version Consistency Audit

| Artifact | Current Value | Status |
|---|---|---|
| `project.godot` (`config/name`) | `NEON NEXUS: Billionaire City` | Consistent (`config/version` is not set; left untouched per safety rules) |
| `export_presets.cfg` — Windows Debug & Release | `file_version="1.0.0.0"`, `product_version="1.0.0.0"`, `product_name="NEON NEXUS: Billionaire City"`, `copyright="MIT License"` | Consistent (`1.0.0`) |
| `export_presets.cfg` — Android Debug/Release APK & AAB | `version/code=1`, `version/name="1.0.0"`, `package/unique_name="com.neonnexus.billionairecity"`, `arm64-v8a` + `x86_64`, `minSdk 24`, `targetSdk 36` | Consistent (`1.0.0`) |
| Signing Credentials in `export_presets.cfg` | All `keystore/*` fields are strictly `""` | Clean (zero secrets committed) |

---

## 4. License & Third-Party Asset Audit

| Component | Source / Count | License / Ownership | Redistribution Status |
|---|---|---|---|
| Game Source Code & Scenes | `scripts/`, `scenes/`, `resources/` | **MIT License** (`LICENSE`, Copyright © 2026 Heavennn07) | Clear — redistributable with `LICENSE` |
| 3D Models | `assets/3d/` (`31` `.glb` files) + `tools/blender/neon_nexus_master_assets.blend` | 100% original project-authored in Blender 5.2.3 LTS (zero external bitmap textures or third-party packs) | Clear |
| Audio | `assets/audio/` (`8` `.wav` files) + `ProceduralAudio` | 100% procedurally synthesized original PCM audio | Clear |
| Textures & Icons | `assets/textures/neon_nexus_icon.png`, `icon.svg` | Project-generated game icon + Godot default SVG icon | Clear |
| Fonts | Godot Engine built-in default font | Bundled with Godot Engine (MIT / Open Font components) | Clear — no third-party `.ttf`/`.otf` files bundled |
| `addons/godot_mcp_toolkit` | v1.1.2 by NPGameDev (`mcp_runtime_server.gd` autoload included in `.pck`, self-disabled in exported builds) | **MIT License** (Copyright © 2026 NPGameDev; MIT covers source code, excludes logo/brand name) | Clear — include MIT copyright notice in `THIRD_PARTY_NOTICES.txt` |
| Godot Engine Runtime | Godot `4.7.2-stable` Windows/Android export templates (incl. Jolt Physics) | **MIT License** (+ standard Godot Engine third-party notices) | Clear — include attribution in `THIRD_PARTY_NOTICES.txt` |

**License Blocker Assessment:** **None.** Zero unclear or unlicensed third-party assets exist in the repository.

---

## 5. Build Environment Audit

| Tool / Component | Status | Verified Version / Details |
|---|---|---|
| Godot 4.7.2 Console & GUI | Ready | `4.7.2.stable.official.ed1daf0bf` |
| Godot 4.7.2 Export Templates | Ready | Exact `4.7.2.stable` match: Windows Debug/Release x86_64, `android_debug.apk`, `android_release.apk`, `android_source.zip` |
| OpenJDK | Ready | `21.0.8` LTS (`C:\Program Files\Java\jdk-21`) |
| Android SDK & Build Tools | Ready | `platforms/android-36`, `build-tools/36.1.0`, `platform-tools` (`adb 1.0.41 / 36.0.0`), `cmdline-tools/latest` |
| Android Gradle Build Template | Ready | `res://android/build/build.gradle` installed (Git-ignored via `/android/`) |
| Local Debug Keystores | Present | Present at `%APPDATA%\Godot\keystores\debug.keystore` and `%USERPROFILE%\.android\debug.keystore` |
| Production Android Upload Keystore | **Missing (Blocked)** | Not supplied; `tools/export_build.ps1` intentionally blocks unsigned release APK/AAB exports |
| Repeatable Build Scripts | Ready | `tools/export_build.ps1` + 5 `.bat` wrappers |

---

## 6. Identified Blockers & Platform Readiness

| Platform / Item | Status | Details |
|---|---|---|
| **Windows 64-bit Desktop (`x86_64`)** | **READY FOR STAGE 3 RE-VERIFICATION** | Needs fresh Release export, standalone launch verification outside editor, `.pck` integrity check, and self-contained ZIP packaging. |
| **Android Debug APK (Dev/QA)** | **READY FOR STAGE 3 RE-VERIFICATION** | Needs fresh Godot export, `apksigner verify` v2/v3 check, `aapt2` manifest verification, and emulator smoke test. **Not eligible** for production release distribution because it is debug-signed. |
| **Android Production APK & AAB** | **BLOCKED (Production Signing)** | No permanent production upload keystore is authorized or supplied, and physical ARM64 smartphone testing has not been performed. Must remain excluded from production downloads on GitHub Releases. |
| **Gameplay QA Regression** | **READY FOR STAGE 3 RE-VERIFICATION** | Must re-run full 36-test deterministic QA suite (`PHASE14_MODE=qa`) before packaging. |
| **Release Screenshots** | **NEEDED (Stage 6)** | Genuine gameplay captures (no editor UI, no debug overlays) must be captured into `docs/releases/screenshots/`. |

---

## 7. Recommended Release Strategy (Stage 2 Preview)

- **Version & Tag:** **`v1.0.0`** (first tagged release; aligns with `1.0.0` / `1.0.0.0` across all Windows and Android presets; zero tag conflicts).
- **Release Branch:** `release/v1.0.0` branched cleanly from `main` (`b116982`).
- **Release Classification:** **Stable Release (`v1.0.0` — Windows 64-bit Desktop)**, explicitly documenting that Android production APK/AAB downloads are unavailable in `v1.0.0` pending production upload keystore provisioning and physical ARM64 smartphone testing.
- **Distribution Artifacts for `v1.0.0`:**
  1. `NeonNexus-Windows-x64-v1.0.0.zip` (self-contained Windows 64-bit game package with `NeonNexus.exe`, `NeonNexus.pck`, `README.txt`, `LICENSE.txt`, `THIRD_PARTY_NOTICES.txt`)
  2. `SHA256SUMS.txt` (verified SHA-256 checksums)
- **Publication Safeguard:** Prepare the complete release candidate, CI workflows, screenshots, docs, and verified local packages on `release/v1.0.0`, then **pause at Stage 9** to present the mandatory publication summary and request explicit user approval before pushing tag `v1.0.0` or publishing the GitHub Release.
