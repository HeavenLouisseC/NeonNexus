# NEON NEXUS: BILLIONAIRE CITY

**Version `1.0.0`** · Godot `4.7.2-stable` (`GL Compatibility`) · **Windows 64-bit Desktop** & **Android (Portrait & Landscape Architecture)** · **MIT License**

A stylized low-poly 3D isometric business empire and city-building tycoon built in **Godot 4.7.2** and **Blender 5.2.3 LTS**. Start as a solo entrepreneur with `$18,000` and a single downtown parcel in **Neon Quarter**, then build, staff, optimize, research, and outcompete rival corporations across 4 specialized city districts and 48 interactive plots.

---

## Screenshots (Captured from v1.0.0 Live Build)

| Main Menu | Sunlit Living City Overview |
| :---: | :---: |
| ![Main Menu](docs/releases/screenshots/01_main_menu.png) | ![City Overview](docs/releases/screenshots/02_city_overview.png) |

| Business Portfolio Management | Business Inspector & Diagnostics |
| :---: | :---: |
| ![Business Management](docs/releases/screenshots/03_business_management.png) | ![Business Inspector](docs/releases/screenshots/04_business_inspector.png) |

| 16-Tech Simulation-Clock Research Tree | AI Rival Corporations & Market Share |
| :---: | :---: |
| ![Research System](docs/releases/screenshots/05_research_system.png) | ![Rival Companies](docs/releases/screenshots/06_rival_companies.png) |

| Mobile Portrait UI (9:16) | Mobile Landscape UI (16:9) |
| :---: | :---: |
| ![Mobile Portrait](docs/releases/screenshots/07_mobile_portrait.png) | ![Mobile Landscape](docs/releases/screenshots/08_mobile_landscape.png) |

---

## Download & Installation (`v1.0.0`)

Download the latest packaged build from the [GitHub Releases](https://github.com/HeavenLouisseC/NeonNexus/releases) page:

- **Windows 64-bit (`NeonNexus-Windows-x64-v1.0.0.zip`):** Self-contained portable Stable Release build (no Godot Editor required). Verify integrity with `SHA256SUMS.txt` and follow [docs/releases/WINDOWS_INSTALLATION.md](docs/releases/WINDOWS_INSTALLATION.md).
- **Android Debug / Dev Build (`NeonNexus-Android-Debug-v1.0.0.apk`):** Included in `v1.0.0` explicitly as a **debug-signed development/testing build** (`arm64-v8a` + `x86_64`, verified on Android 16 emulator; **not production-signed for Google Play** and physical ARM64 smartphone testing is pending) — see [docs/releases/ANDROID_INSTALLATION.md](docs/releases/ANDROID_INSTALLATION.md).
- **Full Release Notes:** [docs/releases/v1.0.0.md](docs/releases/v1.0.0.md)

---

## Gameplay Overview & Key Features

### Stylized Low-Poly 3D Living City
- **4 Specialized Districts & 48 Interactive Plots:**
  - **Neon Quarter** (Starter): `+10%` Retail & Civic performance
  - **Harbor Industrial**: `+20%` Industrial output & revenue
  - **Midtown Plaza**: `+20%` Food & Entertainment demand
  - **Apex Tech Spire**: `+25%` Technology & Financial yield
- **31 Custom Low-Poly `.glb` Models (`assets/3d/` + `AssetRegistry`):** Authored in **Blender 5.2.3 LTS** (zero external bitmap textures) covering all **10 building categories (23/23 businesses)** with 5 modular upgrade tiers, **4 MultiMesh vehicle classes**, **stylized pedestrian commuters**, **Harbor cranes/stackers/containers**, **district landmarks**, and **4 batched distant skyline archetypes** — all backed by automatic procedural fallbacks (`AssetRegistry`).
- **Living City Environmental Simulation (`LivingCitySim`):** Zero-physics MultiMesh-batched urban life with up to 84 walking pedestrians, 44 multi-class road vehicles navigating the Central Plaza Roundabout, rising factory smokestack steam, autonomous warehouse delivery drones, and real-time O(1) **Day / Dusk / Night** illumination.
- **4-Channel Procedural Audio (`ProceduralAudio`):** Pure-GDScript synthesized chill synthwave soundtrack, city ambience, and 12 interaction SFX with independent **Master, Music, SFX, and City Ambience** volume sliders plus **Low / Medium / High** density and **Visual Effects** toggles.

### Deep Tycoon Economy, Management & Competition
- **23 Data-Driven Businesses Across 7 Categories:** Retail (`Convenience Store`, `Supermarket`, `Electronics Store`, `Shopping Mall`), Food & Hospitality (`Coffee Shop`, `Bistro Restaurant`, `Fast Food Hub`, `Neon Grand Hotel`), Industrial (`Hydroponic Farm`, `Food Processing Plant`, `Manufacturing Plant`, `Logistics Warehouse`), Entertainment (`Cyber Arcade`, `Holo Cinema`, `Entertainment Complex`), Technology (`Research Laboratory`, `Software Studio`, `Robotics Factory`, `Technology HQ`), Financial (`Nexus Bank`, `Investment Firm`, `Corporate HQ`), and Civic (`Neon Residence`).
- **Operational Diagnostics & Strategy:** Per-business **Open / Pause Operations** (`35%` standby maintenance), **Budget / Standard / Premium** pricing strategy, capacity utilization vs. demand satisfaction, local district saturation, `0–100` Business Health Score, and plain-language root-cause diagnostics.
- **Workforce Specialization:** Recruitment marketplace, skill levels 1–5, 8 specialist roles (`+12%` sector match, `+8%` universal `Shift Manager`), employee training, peak staffing guards, and daily payroll tracking.
- **16-Technology Simulation-Clock Research Tree:** 7 branches (`Business Efficiency`, `Manufacturing`, `Logistics`, `Marketing`, `Automation`, `Advanced Architecture`, `Financial Management`) accelerated by Research Labs, with cancellation refunds.
- **4 Profiled AI Rival Corporations & Market Events:** `Apex Retail Group`, `Vanguard Logistics`, `Nova Horizon Tech`, and `Helios Capital Corp` exerting bounded sector demand pressure, live Player Market Share bars, dynamic Market Events, Special Contracts, and hostile buyout acquisitions.
- **Multi-Criteria 6-Stage Progression & Atomic Save `v2`:** 18 claimable objectives, 12 achievements, Milestone History, live 2D Financial Chart, **Nexus Credit Bank** loans, and atomic versioned JSON saves (`user://saves/`) with non-destructive `v1 -> v2` migration.

---

## Supported Platforms & System Requirements

| Platform | Status in `v1.0.0` | Minimum Requirements |
|---|---|---|
| **Windows 64-bit (`x86_64`)** | **Stable Release — Verified** | Windows 10/11 64-bit, OpenGL 3.3 GPU (tested on Intel Iris Xe at `60.0 FPS`), 4 GB RAM, 150 MB disk |
| **Android Smartphones** | **Architecture & Debug APK Verified (Production Signing Pending)** | Android 7.0+ (API `24`, target API `36`), `arm64-v8a` / `x86_64`, OpenGL ES 3.0, Portrait & Landscape |
| **iOS** | **Future Target** | Not yet built (requires macOS + Xcode + Apple signing); `PlatformManager` is iOS-ready |

---

## Controls

### Windows PC (Keyboard & Mouse)
| Action | Input |
| :--- | :--- |
| Pan Camera | `W` `A` `S` `D`, Arrow Keys, or Middle/Right-Mouse Drag |
| Rotate Camera | `Q` / `E` |
| Zoom In / Out | Mouse Wheel |
| Reset Camera View | `R` |
| Select Plot / Inspect Building | Left-Click |
| Confirm Construction | Left-Click on green owned plot |
| Cancel Placement / Close Panel | Right-Click or `Esc` |
| Pause / Resume Simulation | `Space` |
| Simulation Speed `1x` / `2x` / `4x` | `1` / `2` / `3` |

### Android / Touchscreen
| Action | Gesture / Control |
| :--- | :--- |
| Pan Camera | 1-Finger Drag (`12 px` tap deadzone) |
| Zoom In / Out & Orbit | 2-Finger Pinch / Spread & 2-Finger Twist (plus `Rot L / Rot R / Reset` buttons) |
| Select Plot / Building | Single Tap (tap empty space to deselect) |
| Construct Building | Select in Build Drawer -> Tap Plot to Preview -> Tap **Confirm Build** |
| Close Panel / Cancel Placement | Close button or Android Back gesture |

---

## Building & Exporting From Source (Developers)

1. Open `project.godot` in **Godot `4.7.2-stable`** (press **F5** to run).
2. Preconfigured export presets live in [export_presets.cfg](export_presets.cfg) (`/builds/`, `/android/`, `/release/` are `.gitignore`d; zero private keys committed):
   ```cmd
   tools\export_windows_debug.bat
   tools\export_windows_release.bat
   tools\export_android_debug.bat
   tools\export_android_release.bat   :: requires GODOT_ANDROID_KEYSTORE_RELEASE_* env vars
   tools\export_android_aab.bat       :: requires res://android/build/ + GODOT_ANDROID_KEYSTORE_RELEASE_* env vars
   ```
3. **Export & Release Documentation:**
   - [docs/EXPORT_ENVIRONMENT_AUDIT.md](docs/EXPORT_ENVIRONMENT_AUDIT.md) · [docs/GITHUB_RELEASE_AUDIT.md](docs/GITHUB_RELEASE_AUDIT.md)
   - [docs/WINDOWS_EXPORT_GUIDE.md](docs/WINDOWS_EXPORT_GUIDE.md) · [docs/ANDROID_EXPORT_GUIDE.md](docs/ANDROID_EXPORT_GUIDE.md)
   - [docs/ANDROID_SIGNING_GUIDE.md](docs/ANDROID_SIGNING_GUIDE.md) · [docs/EXPORT_BUILD_WORKFLOW.md](docs/EXPORT_BUILD_WORKFLOW.md)
4. **GitHub Actions CI / Release Automation:**
   - [.github/workflows/release-validation.yml](.github/workflows/release-validation.yml) — Validates repo hygiene, preset security, and runs the **36-test Godot `4.7.2-stable` QA suite** on every push/PR to `main`.
   - [.github/workflows/release.yml](.github/workflows/release.yml) — Tag-triggered (`v*`) reproducible Windows x64 Release builder + `SHA256SUMS.txt` generator (skips Android production signing safely unless optional signing secrets are configured).

---

## Project Architecture

```text
res://
  assets/               # 31 original Blender .glb models, 8 procedural WAV SFX, custom game icon
  resources/businesses/ # Drop BusinessDefinition .tres files here to add new businesses automatically
  scenes/               # main_menu.tscn, game_main.tscn
  scripts/              # core/, economy/, progression/, saving/, buildings/, city/, camera/, ui/
  docs/                 # Phase 14-15 reports, export guides, and docs/releases/ (v1.0.0 notes, guides, screenshots)
  tests/                # Deterministic 36-test QA suite (qa_verifier.gd) & benchmark/visual QA runners
  tools/                # Repeatable export scripts (export_build.ps1 + .bat wrappers) & master Blender file
  .github/workflows/    # Automated release validation & tag-triggered release build workflows
```

---

## Known Limitations
- **Android Production Signing & Physical Device QA:** Production-signed Android APK/AAB packages are not yet included in `v1.0.0` (awaiting permanent upload keystore provisioning and physical `arm64-v8a` smartphone testing; Android 16 emulator runtime is verified).
- **Unsigned Windows Executable:** `NeonNexus.exe` is not Authenticode-signed; Windows SmartScreen may prompt on first run (verify downloads using `SHA256SUMS.txt`).
- **Windows `.ico` Embedding:** Optional `rcedit` icon embedding is left blank so exports succeed cleanly without external tools; runtime window/taskbar icons use `res://assets/textures/neon_nexus_icon.png`.

---

## Credits, Attributions & License
- **Game Design, Programming, 3D Models & Procedural Audio:** Heavennn07 (100% original Blender 5.2.3 LTS models and synthesized PCM audio; zero external asset packs).
- **Game Engine:** [Godot Engine 4.7.2-stable](https://godotengine.org/) (MIT License) & Jolt Physics (MIT License).
- **Editor Tooling:** [Godot MCP Toolkit v1.1.2](https://github.com/NPGameDev/godot-mcp-toolkit) by NPGameDev (MIT License; runtime stub disabled in exported builds).
- **License:** Distributed under the **MIT License** — see [LICENSE](LICENSE).
