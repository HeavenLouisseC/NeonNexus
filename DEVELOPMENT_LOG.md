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
