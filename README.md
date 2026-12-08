# NEON NEXUS: BILLIONAIRE CITY

A stylized low-poly 3D isometric business empire and city-building tycoon built in **Godot 4.7** using GDScript and the **Godot MCP Toolkit by NPGameDev**, supporting **Windows PC** and **Android smartphones** in both **Portrait and Landscape** orientations with one unified simulation and shared atomic Save v2 architecture.

Start as a small entrepreneur with `$18,000` and a single downtown parcel in **Neon Quarter**, then expand across 4 specialized city districts into a multi-sector corporate superpower.

---

## Key Features

### Stylized Low-Poly 3D City
- **4 Specialized Districts & 48 Interactive Plots**:
  - **Neon Quarter** (Starter): +10% Retail & Civic performance
  - **Harbor Industrial**: +20% Industrial output & revenue
  - **Midtown Plaza**: +20% Food & Entertainment demand
  - **Apex Tech Spire**: +25% Technology & Financial yield
- **Blender-to-Godot 3D Asset Pipeline (`assets/3d/` + `AssetRegistry`)**: **31 custom Futuristic Low-Poly Neo-Urbanism `.glb` models** authored in **Blender 5.2.3 LTS** (zero bitmap textures):
  - **All 10 Building Categories (23 / 23 Businesses)**: Retail, Hospitality Bistro, Industrial Factory, Logistics Warehouse, Hydroponic Farm, Entertainment Venue, Technology HQ, Financial Bank, Corporate HQ, and Residential — each with 5 modular upgrade tiers.
  - **4 MultiMesh Road Vehicle Classes**: Cyber Sedan, Executive SUV, Metro Transit Shuttle, and Industrial Delivery Van.
  - **Stylized Pedestrians**: MultiMesh modular commuter kit (`+0` extra draw calls) plus a 24-frame looping `WalkCycle` reference character.
  - **11 Environment & District Props + 4 Batched Distant Skyline Archetypes**: Batched streetlamps & hex tree planters, Harbor Ship-to-Shore gantry cranes, container reach-stackers, freight floodlight towers, corrugated shipping containers, benches, holo-kiosks, transit shelters, district pylons, the animated Central Nexus Monument, and 4 district-themed distant bay skyline silhouettes.
- **Mandatory Procedural Fallbacks**: `AssetRegistry` (`scripts/core/asset_registry.gd`) automatically falls back to Phase 11 procedural geometry if any optional `.glb` asset is missing or disabled, preserving 100% playability and bit-for-bit identical economy simulation.
- **5-Tier Building Evolution**: Every business transforms visually from Level 1 storefronts through Level 5 Landmark Skyscrapers complete with glowing perimeter neon collars, operational rotors, and rotating holographic halo rings.
- **Living City Environmental Simulation (`LivingCitySim`)**: Zero-physics MultiMesh-batched urban life: up to 84 stylized walking pedestrians (varied outfits, hip-pivoted stride animation, plaza promenade strolls, and dynamic visits into active businesses), up to 44 custom 4-class road vehicles navigating smoothly around the Central Plaza Roundabout, rising factory smokestack steam puffs, and autonomous warehouse delivery drones.
- **4 Distinct District Personalities**: Neon Quarter cantilevered benches & cyan gateway pylons, Harbor Industrial waterfront cranes, corrugated shipping containers & amber floodlights, Midtown Plaza magenta holo-billboard kiosks, and Apex Tech Spire sleek glass smart transit shelters.
- **Dynamic Day / Dusk / Night Illumination**: Real-time O(1) shared-material emission scaling dims streetlights at noon and illuminates warm interior windows, vibrant neon signs, streetlamps, and vehicle headlights as dusk and night fall across both custom `.glb` and procedural geometry.
- **4-Channel Procedural Audio & Configurable Density**: Pure-GDScript PCM synthesizer (`ProceduralAudio`) delivering a seamless looping chill synthwave soundtrack, warm city/traffic ambience, and 12 interaction SFX with independent **Master, Music, SFX, and City Ambience** volume sliders plus **Low / Medium / High** Living City density and **Visual Effects** toggles.
- **Zero External Paid Dependencies**: All 3D models (`tools/blender/neon_nexus_master_assets.blend` -> `.glb`, zero bitmap textures) and synthesized audio are self-contained inside the repository.

### Interconnected Economic Simulation
- **23 Data-Driven Businesses** across all 7 categories:
  - **Retail**: Convenience Store, Supermarket, Electronics Store, Shopping Mall
  - **Food & Hospitality**: Coffee Shop, Bistro Restaurant, Fast Food Hub, Neon Grand Hotel
  - **Industrial**: Hydroponic Farm, Food Processing Plant, Manufacturing Plant, Logistics Warehouse
  - **Entertainment**: Cyber Arcade, Holo Cinema, Entertainment Complex
  - **Technology**: Research Laboratory, Software Studio, Robotics Factory, Technology HQ
  - **Financial**: Nexus Bank, Investment Firm, Corporate HQ
  - **Civic**: Neon Residence (expands city population & workforce capacity)
- **Centralized Economy Balance (`EconomyConfig`)**: Revenue, maintenance, production/ingredient costs, employee wages, property upkeep, customer demand, supply chain coverage, logistics/automation/finance synergy caps, flagship landmark caps (`Tech HQ`, `Investment Firm`, `Corporate HQ`), unstaffed-loss pressure (making staffing genuinely meaningful), cash-deficit alerts, and tapered rival valuations are all tuned from [economy_config.gd](scripts/economy/economy_config.gd).
- **Live 2D Financial Chart**: Custom-drawn daily Revenue, Expenses, and Net Profit history graph plus full P&L statement and **Nexus Credit Bank** loans.

### Workforce, Progression, Events & Rivals
- **Employee Management & Role Specialization**: Recruitment marketplace, skill levels 1–5, sector-matched specialty bonuses (`+12%` sector match, `+8%` universal `Shift Manager`), strict assignment validation, employee training, peak staffing safeguards, daily payroll/idle-wage tracking, and workforce capacity expansion.
- **Business Operations & Diagnostics**: Per-business **Open / Pause Operations** toggle (`35%` standby maintenance), **Budget / Standard / Premium** pricing strategy, real service capacity utilization vs. local customer demand, district saturation tracking, `0–100` Business Health Score, and plain-language root-cause diagnostics.
- **16-Technology Simulation-Clock Research Tree**: 7 branches (`Business Efficiency`, `Manufacturing`, `Logistics`, `Marketing`, `Automation`, `Advanced Architecture`, `Financial Management`) with simulation-time duration accelerated by Research Labs, active progress tracking, cancellation refunds, and high-cost confirmations.
- **Multi-Criteria 6-Stage Progression & 18 Objectives**: Stages require valuation, business count, profitability, sector diversity, district expansion, research, and acquisitions, paired with **18 Claimable Objectives**, **12 Achievements**, and a persistent **Empire Milestone History**.
- **Active 4-Rival Market Competition**: Dynamic Market Events, Special Business Contracts, and **4 Profiled AI Rival Corporations** (`Apex Retail Group`, `Vanguard Logistics`, `Nova Horizon Tech`, `Helios Capital Corp`) exerting bounded sector demand pressure, displaying live Player Market Share bars, and offering hostile buyouts for permanent sector boosts.

### Persistence, Cross-Platform & Settings
- **Unified Cross-Platform Architecture (`PlatformManager`)**: Single gameplay simulation, economy, and progression engine serving Windows PC and Android smartphones with centralized OS, touchscreen, orientation, safe-area inset, and Android lifecycle (`pause`/`resume`/`back`) handling.
- **Responsive Portrait & Landscape UI**: Desktop & Phone Landscape executive side-by-side workspace plus a deliberately redesigned Portrait mobile interface (compact 2-row Top HUD, swipeable bottom navigation bar, full-width bottom-sheet Inspector, stacked full-width management sheets, and `>= 44–46 px` touch targets).
- **Platform-Aware Mobile & Desktop Graphics Presets**: Independent **Low / Medium / High** presets for Desktop and Mobile (tighter mobile shadow/cull/skyline/crowd budgets and 30 Hz mobile pedestrian updates) with bit-for-bit identical economy determinism.
- **Atomic Versioned JSON Save/Load (`v2` with non-destructive `v1` Migration)**: Shared save format under `user://saves/` (`empire_save.json` + automatic backup & Android pause lifecycle backup to `autosave.json`) using atomic temp-file writes (`.tmp` verification + rename), pre-mutation schema validation, and corruption protection.
- Persistent user settings (`user://settings.cfg`) for audio volume, day/night cycle, autosave, graphics/density preset, and camera sensitivity.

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
| Confirm Construction (Placement Mode) | Left-Click on green owned plot |
| Cancel Placement / Close Drawer | Right-Click or `Esc` |
| Pause / Resume Simulation | `Space` |
| Simulation Speed `1x` / `2x` / `4x` | `1` / `2` / `3` |

### Android / Touchscreen
| Action | Gesture / Control |
| :--- | :--- |
| Pan Camera | 1-Finger Drag (`12 px` tap deadzone) |
| Zoom In / Out & Orbit | 2-Finger Pinch / Spread & Gentle 2-Finger Twist (plus `Rot L / Rot R / Reset` touch pills) |
| Select Plot / Building | Single Tap (tap empty space to deselect) |
| Construct Building | Select in Build Drawer -> Tap Plot to Preview -> Tap **Confirm Build** (or tap previewed plot again) |
| Close Panel / Cancel Placement | Close button or Android Back gesture/button |
| Speed Cycle (Portrait) | Single-thumb Speed Cycle button (`||` / `1x` / `2x` / `4x`) |

---

## Project Architecture

```text
res://
  assets/
    3d/               # 31 custom Blender-exported .glb assets (10 buildings, 4 vehicles, 2 characters, 11 props, 4 skyline archetypes)
    audio/            # 8 synthesized procedural WAV SFX
    textures/         # Custom generated game icon
  resources/
    businesses/       # Drop custom BusinessDefinition .tres files here to extend catalog!
  scenes/
    main/game_main.tscn
    menus/main_menu.tscn
  scripts/
    core/             # PlatformManager, AssetRegistry, GameState, BusinessCatalog, AudioManager, ProceduralAudio, FormatUtils, GameMain
    economy/          # EconomyConfig, EconomyManager (simulation clock, P&L, supply chain)
    progression/      # ProgressionManager (research, stages, objectives, events, rivals)
    saving/           # SaveManager (atomic versioned JSON v2 save/load + v1 migration + autosave)
    buildings/        # BusinessDefinition, BuildingMeshBuilder (GLB + procedural fallback), BuildingInstance
    city/             # CityWorld (48 plots, 4 district themes, Harbor machinery, batched skyline, touch picking/placement, lighting, VFX), LivingCitySim
    camera/           # CityCamera (desktop + multi-touch pan/pinch/twist isometric rig)
    ui/               # UITheme, GameHUD, InspectorPanel, ManagementPanels, FinanceChart, ToastManager, MainMenu, MainMenuResponsive
  docs/
    EXPORT_*.md, WINDOWS_EXPORT_GUIDE.md, ANDROID_EXPORT_GUIDE.md, ANDROID_SIGNING_GUIDE.md  # Godot 4.7.2 Windows & Android export audit, guides & build workflow
    PHASE_14_*.md     # Phase 14 baseline audit, bottleneck findings, MCP status, Windows build & final performance reports
    PHASE_15_*.md     # Consolidated Phase 15 audit, gameplay validation, cross-platform architecture, touch controls, responsive UI, Android export, performance, QA & final reports
  tests/
    qa_verifier.gd    # Deterministic 36-test QA verification suite (Phases 10-15 + Cross-Platform/Android)
    phase14_benchmark_runner.tscn       # Phase 14/15 repeatable GPU benchmark, 36-test QA & visual QA harness
    phase15_responsive_visual_runner.tscn # Consolidated Phase 15 5-aspect Portrait & Landscape UI visual QA runner
    phase15_ui_visual_runner.tscn       # Phase 15 desktop 7-view UI visual QA runner
    phase13_visual_runner.tscn          # Phase 13 portable visual QA & benchmark runner
  tools/
    blender/          # Master Blender source (neon_nexus_master_assets.blend, Godot-ignored via .gdignore)
```

### Extending With New Businesses
Create any `.tres` resource extending `BusinessDefinition` (`res://scripts/buildings/business_definition.gd`) and place it in `res://resources/businesses/`. `BusinessCatalog` automatically discovers and registers it at startup with zero economy code changes.

---

## Running & Exporting (Windows Desktop & Android)

1. Open `project.godot` in **Godot 4.7.2-stable** (or press **F5** in the Godot Editor).
2. The game boots directly into the animated 3D Main Menu (`res://scenes/menus/main_menu.tscn`).
3. Five preconfigured Godot `4.7.2-stable` export presets live in [export_presets.cfg](export_presets.cfg) (`/builds/` and `/android/` are `.gitignore`d; zero private keys or passwords committed):
   - **`Windows Desktop (Debug)`** -> `builds/windows/debug/NeonNexus.exe` (`+ .pck`, `+ .console.exe` — **exported & verified**)
   - **`Windows Desktop (Release)`** -> `builds/windows/release/NeonNexus.exe` (`+ .pck`, GUI-only — **exported & live GPU-launched**)
   - **`Android Debug APK`** -> `builds/android/debug/NeonNexus-debug.apk` (`arm64-v8a` + `x86_64`, **exported, `apksigner` v2+v3 verified, and tested live on Android 16 Emulator**)
   - **`Android Release APK`** -> `builds/android/release/NeonNexus-release.apk` (preset validated; supply production keystore locally via env vars)
   - **`Android Release AAB`** -> `builds/android/release/NeonNexus-release.aab` (Google Play Gradle `8.11.1` / AGP `8.6.1` AAB pipeline verified via official `android_source.zip`; supply production keystore locally via env vars)
4. **One-Command Repeatable Build Scripts** (`tools/export_build.ps1` + `.bat` wrappers — automatically set `GODOT_MCP_RUNTIME=0` and verify output files):
   ```cmd
   tools\export_windows_debug.bat
   tools\export_windows_release.bat
   tools\export_android_debug.bat
   tools\export_android_release.bat   :: requires GODOT_ANDROID_KEYSTORE_RELEASE_* env vars
   tools\export_android_aab.bat       :: requires res://android/build/ + GODOT_ANDROID_KEYSTORE_RELEASE_* env vars
   ```
5. **Export Documentation**:
   - [docs/EXPORT_ENVIRONMENT_AUDIT.md](docs/EXPORT_ENVIRONMENT_AUDIT.md) — Environment audit (Godot, templates, SDK, JDK, Gradle)
   - [docs/WINDOWS_EXPORT_GUIDE.md](docs/WINDOWS_EXPORT_GUIDE.md) — Windows Debug & Release export and verification guide
   - [docs/ANDROID_EXPORT_GUIDE.md](docs/ANDROID_EXPORT_GUIDE.md) — Android APK & Gradle AAB export, verification & emulator testing guide
   - [docs/ANDROID_SIGNING_GUIDE.md](docs/ANDROID_SIGNING_GUIDE.md) — Debug vs. Production Play App Signing keystore guide
   - [docs/EXPORT_BUILD_WORKFLOW.md](docs/EXPORT_BUILD_WORKFLOW.md) — Repeatable CLI/script build workflow & safety rules

## Platform Support Status (Windows, Android & Future iOS)
- **Windows PC:** Fully supported, standalone `.exe` verified, locked `60.0 FPS` on Intel Iris Xe.
- **Android Smartphones:** Fully implemented for Portrait & Landscape (`minSdk 24`, `arm64-v8a` + `x86_64`, GL Compatibility / OpenGL ES 3.0, ETC2/ASTC). Verified live on **Android 16 (`1080x2400` / `2400x1080`) Emulator**; physical ARM64 smartphone testing and production Play Store signing remain pre-launch release steps.
- **Future iOS Support:** Not yet built or tested (requires macOS + Xcode + Apple signing credentials); `PlatformManager` already isolates `is_ios()`, safe-area insets, sensor orientation, and touch controls for clean future expansion.

## Performance Optimization Highlights (Phases 14–15)
- **Cached Building Tier Merging**: Static tiers per `(arch_style, level)` merge into a single shared `ArrayMesh` (`5–6` surfaces vs `20–26`), preserving independent per-business colors.
- **Single-Mesh Plot Grid & Environment Batching**: Merged 4-strip plot borders (`192 -> 48` nodes), disabled shadow casting on flat pads/frames, and MultiMesh-batched roads, markings, crosswalks, seawall trim, Harbor cranes/containers/stackers/floodlights, and district props.
- **46.3%–50.2% Desktop Draw-Call Reduction + Mobile Low/Med/High Presets**: Mobile Low eliminates directional shadows/bloom/fog and cuts geometry an additional `39%–51%` (`166 DC` New City, `247–369 DC` 16-building City) with `0` reload-cycle leaks and bit-for-bit economy determinism. See [docs/PHASE_15_PERFORMANCE_REPORT.md](docs/PHASE_15_PERFORMANCE_REPORT.md).

## Known Limitations
- Physical ARM64 Android smartphone testing and production Google Play AAB signing have not yet been executed (emulator launch/rotation/save/lifecycle verified on Android 16 AVD).
- Optional `.ico` native executable icon embedding is left blank in `export_presets.cfg` so exports succeed cleanly without requiring `rcedit`; the in-window & taskbar icon uses `res://assets/textures/neon_nexus_icon.png`.
- If live Godot MCP Toolkit reports `ECONNREFUSED 127.0.0.1:6550` while the editor listens on `6551`, toggle the plugin or restart the Godot Editor to re-publish its port to `%APPDATA%\godot-mcp-toolkit\projects.json` (see [docs/PHASE_14_MCP_STATUS.md](docs/PHASE_14_MCP_STATUS.md)).
