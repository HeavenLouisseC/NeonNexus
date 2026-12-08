# NEON NEXUS: BILLIONAIRE CITY — Development Log

## Phase 0 — Project Audit (Completed)
- **Date**: 2026-12-08
- **Workspace**: `c:\Users\ASUS\Documents\GitHub\NeonNexus`
- **Godot Version**: Godot 4.7.2-stable (`GL Compatibility`, `Jolt Physics`)
- **MCP Connection**: Verified active on `127.0.0.1:6550` (`MCPRuntimeServer` on `6570`).
- **MCP Operations Used**: `project_get_settings`, `editor_get_console`, `autoload_manage`, `discover_tools` (`input_map`, `lsp_code_analysis`, `placeholders`, `debugger`), `project_set_setting`, `folder_create`.

## Phases 1–7 — Full Implementation (Completed)
- **InputMap Configured via MCP** (`input_map_action`, `input_map_event`):
  - `cam_forward` (W/Up), `cam_back` (S/Down), `cam_left` (A/Left), `cam_right` (D/Right), `cam_rotate_left` (Q), `cam_rotate_right` (E), `cam_reset` (R), `sim_toggle_pause` (Space), `sim_speed_1` (1), `sim_speed_2` (2), `sim_speed_3` (3), `cancel_action` (Esc).
- **Procedural Assets Generated via MCP** (`sound_generate`, `texture_generate`):
  - 8 WAV SFX: `ui_click.wav`, `build_construct.wav`, `upgrade_chime.wav`, `cash_coin.wav`, `error_buzz.wav`, `notification_pop.wav`, `research_unlock.wav`, `achievement_fanfare.wav`.
  - Custom game icon: `res://assets/textures/neon_nexus_icon.png` (256x256).
- **Core Scripts Created via MCP**: 21 core scripts across `scripts/core/`, `scripts/economy/`, `scripts/progression/`, `scripts/saving/`, `scripts/buildings/`, `scripts/city/`, `scripts/camera/`, `scripts/ui/`, and `tests/`.
- **Scenes Assembled via MCP**: `res://scenes/main/game_main.tscn` and `res://scenes/menus/main_menu.tscn` (configured as `application/run/main_scene`).

## Phase 8 & 9 — Initial Playtesting & Release Prep (Completed)
- Fixed cyclic autoload dependencies, global shadow warnings, `GameHUD` scene script binding, `ToastManager` synchronous `queue_free()` loop, and `CityCamera` editor hint guard.
- Verified 7/7 deterministic QA tests, camera input simulation, and live screenshots; created `README.md` and `export_presets.cfg`. Merged to `main` via PR #1 (`5a27a25`).

---

## Phase 10 — Commercial Game Quality Audit & Polish (Completed)
- **Date**: 2026-12-08
- **Baseline Audited**: Branch `main` at commit `5a27a25`, Godot 4.7.2 + MCP Toolkit live.

### Critical Defects Discovered During Audit
1. **Economy — Unstaffed Free-Profit Loophole**: At `automation_floor = 0.28`, all 23 businesses were profitable with 0 employees (e.g., Convenience Store `+$362/d`, Corporate HQ `+$476,160/d`), making workforce management optional.
2. **Economy — Late-Game Exponential Payback Collapse**: Corporate HQ paid back in **0.9 days** (`$2.61M/d` profit vs `$2.4M` cost) with no landmark limit and `+250%` finance synergy cap; 24-building unstaffed stress load generated `$13.26M/d`.
3. **Economy — Unreachable Rival Compounding**: Helios Capital Corp compounded 4.5%/day uncapped to `$37.97M` by Day 60 (`$450M+` by Day 120).
4. **Economy — Silent Negative Cash**: Cash could fall below `$0` with no HUD visual warning or crisis guidance.
5. **Visual — Floating Detached Lv4–5 Tower Poles**: Corner neon accents on stepped towers floated out in mid-air detached from tapered upper floors.
6. **Visual — Plain Lv1 Roofs & Blocky Tech Crowns**: Starter shops had empty flat roofs; Tech HQ had a plain solid-blue box roof; outer island corners felt sparse.
7. **UI/Interaction — Toast Overlap & Interrupted Controls**:
   - Top-right `ToastManager` directly overlapped the top of the right-side `InspectorPanel`.
   - Background 1.5s `_rebuild(true)` in `ManagementPanels` destroyed active `HSlider` controls in Settings and closed open `OptionButton` dropdowns in Employees during simulation.
   - Settings slider percentage labels did not live-update during drag; Objectives displayed unformatted raw cash numbers (`13032 / 25000`); Employee assignment dropdown did not show staffing ratios on duplicate businesses; active Market Events were hidden inside Overview.
8. **Performance — Duplicate Mesh/Material Allocations & 60Hz Clock Churn**:
   - `BuildingMeshBuilder` and `CityWorld` allocated brand-new `BoxMesh` & `StandardMaterial3D` per primitive (~16,854 objects / 249.5 MB static RAM on 24 buildings).
   - `EconomyManager._process` emitted `time_updated` every frame (60Hz), driving unnecessary string formatting and lighting updates.

### Improvements Implemented
- **Created `res://scripts/economy/economy_config.gd`**: Centralized all economy tuning constants (`BASE_AUTOMATION_FLOOR = 0.12`, `MAX_FINANCE_SYNERGY = 1.00`, `LEVEL_REVENUE_MULTS`, `RIVAL_MAX_VALUATION_MULT = 4.5`, etc.).
- **Rebalanced `business_catalog.gd`, `business_definition.gd`, `economy_manager.gd`, `game_state.gd`, `progression_manager.gd`**:
  - Realistic 4–7 day early/mid payback curves; **every commercial business now loses money unstaffed (`-$64/d` to `-$12,331/d`)** until staffed or automated.
  - Added flagship `max_instances` caps (`tech_hq: 2`, `investment_firm: 3`, `corporate_hq: 2`).
  - Replaced unbounded rival compounding with smooth logistic tapering (`Helios` Day 60 `$37.97M -> $8.91M`, Day 90 `$11.50M` within cap).
  - Added Cash Flow Deficit warning notification & Rose Red HUD cash state when `< $0`.
  - Throttled `time_updated` to ~3 in-game minute intervals (`>= 0.05h`).
- **Upgraded `building_mesh_builder.gd`, `building_instance.gd`, `city_world.gd`**:
  - Added static shared Material Cache + shared unit `BoxMesh`/`SphereMesh`/`CylinderMesh`/`TorusMesh` caches.
  - Replaced detached Lv4–5 corner poles with grounded plinth uplights; upgraded Tech crowns with glass mullions + dual roof fins; added Lv1 rooftop HVAC/solar/neon signs & side windows; added central crosswalks, perimeter greenery, Harbor freight piers/cranes, and brighter sunlit daytime lighting.
- **Upgraded `game_hud.gd`, `inspector_panel.gd`, `management_panels.gd`, `main_menu.gd`**:
  - Moved `ToastManager` to top-center (auto-offset below Placement Banner).
  - Added clickable Active Market Event pill on Top HUD Bar.
  - Added `Assigned Team` mini-roster with 1-click `Train` + next-level staffing preview (`Needs 3 staff (+1)`) in Inspector.
  - Blocked background rebuilds on `settings`/`employees` and while mouse buttons are held; added live slider labels + SFX Volume slider; sorted & currency-formatted Objectives; added `[assigned/req staff]` tags in Employee dropdown; tightened Main Menu HeroCard & Onboarding Card.

### Regression & Telemetry Results (After Phase 10)
- **`lsp_project_diagnostics(include_warnings: true)`**: **22 scanned, 22 clean, 0 errors, 0 warnings**.
- **`QAVerifier.run_all()` (9 / 9 PASS, 0 runtime errors in `debugger_get_log`)**:
  1. `Initial State`: **PASS**
  2. `Construction & Invalid Placement Guard`: **PASS**
  3. `Employee Recruitment, Staffing & Training`: **PASS** (`eff=0.12->1.00`)
  4. `Deterministic 24h Economy Simulation`: **PASS** (`rev=1434.7 exp=680.0 expected_profit=754.7 actual=754.7 err=0.00`)
  5. `Building Upgrades & Supply Chain Synergy`: **PASS** (`lv1=1435 -> lv2=2367`, `supply=0.94->1.31`)
  6. `Research Modifiers & Bank Loans`: **PASS**
  7. `Versioned Save/Load & Double-Load Integrity`: **PASS**
  8. `Unstaffed Loss Pressure & Flagship Landmark Cap`: **PASS** (`unstaffed=-165`, `corp_hq=true/true/false`)
  9. `Tapered 90-Day Rival Valuation Cap`: **PASS** (`helios_day90=11,495,100`, `all_within_cap=true`)
- **Performance Telemetry (Intel Iris Xe, GL Compatibility, 24 Lv1–5 Buildings Stress Load)**:
  - **FPS**: `60.0 FPS` steady
  - **Heavy Load Memory**: `249.5 MB -> 238.9 MB` (`-10.6 MB` savings even with new city ambience props & Lv1 rooftop geometry)
  - **Heavy Load Scene Nodes / Objects**: `3,864 -> 3,629 nodes`, `16,854 -> 15,804 objects`
  - **Primitives / Draw Calls**: `20,316` primitives, `262` draw calls
- **Visual Comparison**: Verified before/after screenshots of Main Menu skyline, Daytime gameplay + Lv1 details + Event pill + Assigned Team Inspector, and formatted/sorted Objectives drawer.

---

## Phase 11 — The Living City Experience & Release Engineering (Completed)
- **Date**: 2026-12-08
- **Branch**: `feat/phase-11-living-city` (preserved Phase 10 polish & Inspector out-of-bounds fix cleanly in commit `64a8e3e` before beginning Phase 11).
- **Tooling Note**: Godot 4.7.2-stable GUI editor was running locally (`PID 24676`, MCP plugin bound on `127.0.0.1:6551`), while `call_mcp_tool` was detached in this post-restart host turn. All compilation, live OpenGL 3.3 runtime tests, 1600x900 visual screenshot captures, performance benchmarks, and Windows export checks were executed directly via Godot 4.7.2 CLI (`Godot_v4.7.2-stable_win64_console.exe`).

### Key Fixes & Features Implemented
1. **Inspector Right-Edge Overflow Fix** (`scripts/ui/inspector_panel.gd`, `scripts/ui/management_panels.gd`):
   - Replaced unwrapped long district description in `_build_purchasable_plot_inspector` `_add_kv` with a wrapped inner info card (`+10% Retail` badge + wrapped description), added `clip_contents = true` on both side panels, added ellipsis/wrap guards on headers & KV rows, and switched `_clear()` to `remove_child` before `queue_free`. Verified exact bounds: `pos_x=1258.0, width=330.0, right=1588.0 / 1600.0 (within_bounds=true)`.
2. **Living City Environmental Simulation** (`scripts/city/living_city_sim.gd`):
   - Pooled `MultiMeshInstance3D` system rendering up to **84 walking pedestrians** (8 outfit colors, varied height/skin tones, leg stride animation, right-hand sidewalk lane offsets, plaza strolls, and dynamic visits into active shop entrances), up to **44 multi-class vehicles** (Cyber-Sedan, Executive SUV, Metro Transit Shuttle, Industrial Delivery Van with glowing headlights/taillights, same-lane spacing, and smooth roundabout curving around the Central Plaza Monument), **32 factory steam puffs**, and **12 warehouse delivery drones** — all in ~11 batched draw calls with zero physics bodies.
3. **Building & District Visual Identity** (`scripts/buildings/building_mesh_builder.gd`, `scripts/city/city_world.gd`, `scripts/buildings/building_instance.gd`):
   - Distinct architectural silhouettes & operational `ActivityRotor` animations per category (Retail framed glass doors & bollards, Hospitality patio umbrellas & lanterns, Industrial pressurized tank & spinning exhaust turbine, Entertainment beacon prism, Tech quantum radar dish, Financial entrance colonnade pillars, Residential balcony eco-planters).
   - 4 district environmental personalities: Neon Quarter planter benches/pylons, Harbor Industrial shipping containers/floodlight masts/cranes, Midtown Plaza magenta holo-billboard kiosks, Apex Tech Spire glass transit shelters.
4. **Dynamic Day/Dusk/Night Illumination & Player Feedback** (`building_mesh_builder.gd`, `building_instance.gd`, `city_world.gd`, `game_hud.gd`):
   - O(1) shared-material emission scaling for windows (`day=0.16 -> night=0.77`), neon signage, streetlamps, and vehicle headlights.
   - Land purchase emerald ring pulse, district unlock expanding beacon + smooth camera focus, construction cyan ring wave, golden upgrade shockwave + 6 sparkle cubes, and animated top-center Achievement/Stage showcase banner.
5. **4-Channel Procedural Audio & Configurable Density** (`scripts/core/procedural_audio.gd`, `scripts/core/audio_manager.gd`, `scripts/ui/management_panels.gd`, `scripts/ui/main_menu.gd`, `scripts/core/game_state.gd`):
   - Synthesized pure-GDScript PCM 16-bit looping chill synthwave soundtrack, warm city/traffic ambience loop, and 4 additional feedback SFX (`land_buy`, `hire`, `district`, `menu_transition`).
   - Added independent **Master / Music / SFX / City Ambience** sliders, **Low / Medium / High Living City Density** selector, and **Visual Effects** toggle to both In-Game and Main Menu Settings.
6. **Release Engineering Audit** (`export_presets.cfg`, `.gitignore`):
   - Fixed a latent release startup bug in `export_presets.cfg`: removed `addons/godot_mcp_toolkit/*` from `exclude_filter` so the export-safe self-destructing `MCPRuntimeServer` autoload closure does not fail at startup; excluded `tests/*` and markdown docs cleanly; added `/build/` to `.gitignore`.
   - Ran `Godot_v4.7.2-stable_win64_console.exe --headless --export-release "Windows Desktop"`: verified Godot 4.7.2 export templates are not yet installed at `C:/Users/ASUS/AppData/Roaming/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe` (documented manual installation steps in `README.md`).

### Phase 11 Tests & Performance Benchmarks (Intel Iris Xe, GL Compatibility, 1600x900)
- **Automated QA Suite (`tests/qa_verifier.gd` via `tests/phase11_visual_runner.tscn`)**: **12 / 12 PASS**, 0 errors:
  - All 9 Phase 10 economy/save/guard tests: **PASS** (`err=0.00` on 24h sim)
  - Test 10 (`Living City Density & Business Activity`): **PASS** (`peds=15/30/43`, `vehs=9/18/26`, `steam=5`, `drones=2`)
  - Test 11 (`4-Channel Procedural Audio & Settings Persistence`): **PASS** (`sfx_count=12`, `missing=0`, settings round-trip verified)
  - Test 12 (`Dynamic Day/Night Window Illumination`): **PASS** (`window_emit day=0.16 -> night=0.77`)
- **Steady-State Living City Performance (12 Multi-Level Buildings Across 4 Districts)**:
  - **Low Density**: `30 peds`, `17 vehicles`, `3 steam`, `1 drone` — `363` draw calls, `57,772` primitives, `104.7 MB` static RAM
  - **Medium Density (Default)**: `58 peds`, `32 vehicles`, `5 steam`, `2 drones` — **`60.0 FPS`**, `360` draw calls, `57,826` primitives, **`104.5 MB` static RAM**
  - **High Density**: `84 peds`, `44 vehicles`, `7 steam`, `2 drones` — **`58.0 FPS`**, `341` draw calls, `56,554` primitives, **`104.5 MB` static RAM**
  - **24-Building Heavy Stress Static RAM**: `228.9 MB` (down `-10.0 MB` vs Phase 10's `238.9 MB` and `-20.6 MB` vs pre-Phase 10's `249.5 MB`).
- **Visual Captures Inspected (1600x900)**: Verified Main Menu with living pedestrians/traffic, Available Plot `$2,900` Inspector bounds fix, Sunlit Daytime living city, Electric Nighttime illuminated city with steam/traffic/cash popups, and 4-channel Audio Mixer + Density Settings panel.

