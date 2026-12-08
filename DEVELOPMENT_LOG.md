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

---

## Phase 12 — Professional 3D Asset Pipeline: Blender to Godot (Completed)
- **Date**: 2026-12-08
- **Branch**: `feat/phase-12-blender-asset-pipeline` (branched cleanly from merged `main` at `d69518e`, preserving Phase 10 `64a8e3e` and Phase 11 `d54f9ba`).
- **Dual-MCP Discovery & Tooling**:
  - **Blender MCP (`blender`)**: Connected live to **Blender 5.2.3 LTS** (`127.0.0.1:9876`, native addon v2.3, protocol 19). Used `get_addon_status`, `get_scene_info`, `execute_blender_code`, and `look` for modeling, UV projection, visual multi-angle inspection, and native `bpy.ops.export_scene.gltf(export_format='GLB')` export.
  - **Godot MCP Toolkit (`godot-mcp-toolkit`)**: Live Godot 4.7.2 editor (`PID 24676`) had its plugin listening on `127.0.0.1:6551`, while the untouched `.mcp.json` server targeted default port `127.0.0.1:6550` (`CONNECT_FAILED`). Preserved `.mcp.json` untouched per policy and executed Godot `4.7.2-stable` CLI (`--headless --import` + GPU visual/QA test runs) for all `.glb` imports, automated tests, benchmarks, and 1600x900 screenshots.

### Pipeline Architecture & Assets Delivered
1. **Standards & Audit Documentation**: Authored `PHASE_12_ASSET_AUDIT.md`, `PHASE_12_ASSET_PLAN.md`, `PHASE_12_ASSET_CATALOG.md`, `assets/3d/materials/MATERIAL_CONVENTIONS.md`, and `assets/3d/animations/ANIMATION_CONVENTIONS.md`.
2. **Fault-Tolerant Asset Resolver (`scripts/core/asset_registry.gd`)**:
   - Central cached `.glb` `PackedScene` and named-mesh extractor supporting `force_procedural_fallback` for deterministic QA testing.
   - Maps Blender semantic material slots (`Mat_Base`, `Mat_Accent`, `Mat_Dark`, `Mat_Glass`, `Mat_WarmWindow`, `Mat_Neon`, `Mat_Foliage`, `Mat_Veh*`, `Mat_Ped*`, `Mat_Prop*`) onto shared O(1) runtime materials so Day/Dusk/Night emission scaling, per-business palettes, and placement ghost previews work identically on custom Blender meshes with **0 bitmap textures**.
3. **21 Custom `.glb` Assets Exported & Imported (`21/21` clean `.glb.import` files, `~1.23 MB` total)**:
   - **7 Signature Buildings (`assets/3d/buildings/`)**: Retail Store (`1,840` tris), Hospitality Bistro (`1,628` tris), Industrial Factory (`1,628` tris + silo `ActivityRotor`), Entertainment Venue (`2,476` tris + Lv1 beacon `ActivityRotor`), Technology HQ (`1,948` tris + Lv1 scanner `ActivityRotor`), Financial Institution (`1,464` tris), and Corporate HQ (`1,608` tris). Each preserves all 5 modular upgrade tiers (`Tier1_Base`–`Tier5_Upgrade` + `RoofOnly_Lv1`) while `warehouse`, `industrial_farm`, and `residential` remain cleanly procedural.
   - **4 Vehicle Classes (`assets/3d/vehicles/`)**: Cyber Sedan (`336` tris), Executive SUV (`348` tris), Metro Transit Shuttle (`404` tris), Industrial Delivery Van (`372` tris), batched into 4 per-class `MultiMeshInstance3D` nodes in `LivingCitySim` with dynamic night headlight/taillight scaling and fleet color tinting.
   - **2 Pedestrian Assets (`assets/3d/characters/`)**: MultiMesh-ready modular `char_pedestrian_kit.glb` (`516` tris, hip-pivoted boots + jacket torso + swept-hair/visor head, **+0 draw calls** over Phase 11) plus animated 24-frame `WalkCycle` reference `char_pedestrian_citizen.glb`.
   - **8 Environment & District Props (`assets/3d/environment/`, `assets/3d/districts/`)**: `prop_streetlamp` (batched into 2 MultiMeshes for 16 boulevard lamps), `prop_tree_planter` (batched into 1 MultiMesh for 16 perimeter trees), `prop_bench`, `prop_shipping_container`, `prop_holo_kiosk`, `prop_transit_shelter`, `prop_district_pylon`, and animated `prop_nexus_monument`.
   - Retained clean master source at `tools/blender/neon_nexus_master_assets.blend` (`305.2 KB`) behind `tools/blender/.gdignore` and excluded from `export_presets.cfg`.

### Structural Issues Caught & Resolved During Staged Gates
- **Stage 3/4 Visual Gate**: Fixed Tier 3 Retail Store atrium columns covering glass, replaced full-area neon roof slab with crisp perimeter `neon_collar` strips across all buildings, cut per-tier materials to `<= 5–6` slots, and restricted directional shadow casting to structural tiers (`Tier1`–`Tier3`), dropping Stage 4 draw calls from `533 -> 391` and RAM from `112.7 MB -> 100.7 MB`.
- **Stage 5 Export Guard**: Fixed `NNTools.stats_and_export` to unhide target collections before selection and assert non-empty export sizes (`> 2 KB`), preventing empty exports from hidden collections.
- **Stage 8 Import Hygiene**: Relocated master `.blend` out of `assets/3d/` into `tools/blender/` with `.gdignore` so headless Godot never invokes the `.blend` auto-importer.
- **Stage 9 Visual QA**: Caught plaza pedestrians (`r = 4.25 m`) grazing roundabout vehicles (`r ≈ 4.10 m`) in the Central Plaza close-up; moved plaza walkers cleanly onto the elevated octagonal plaza promenade (`r = 3.32 m, y = 0.36 m`), verified zero overlap in re-capture.

### Phase 12 Regression Tests & Benchmarks (Intel Iris Xe, GL Compatibility, 1600x900)
- **Automated QA Suite (`tests/qa_verifier.gd` via `tests/phase12_visual_runner.tscn`)**: **15 / 15 PASS**, `0` failures:
  - All 12 Phase 10/11 economy, save/load, density, audio, and day/night tests: **PASS**
  - Test 13 (`Phase 12 Blender GLB Asset Integrity`): **PASS** (`buildings=7/7`, `rising=7/7`, `vehicles=true`, `peds=true`, `props=8/8`)
  - Test 14 (`Phase 12 Procedural Fallback & Economy Parity`): **PASS** (`bldg/veh/ped = procedural_fallback`, `rev_match=true`, `profit_match=true`)
  - Test 15 (`Phase 12 Custom GLB Night Emission & Ghost Preview`): **PASS** (`src=blender_glb`, `emit=0.16->0.77`, `ghost=true`)
- **Steady-State Performance Comparison (Phase 11 12-Bldg Procedural vs. Phase 12 16-Bldg Full Blender City)**:
  - **Medium Density (`58` peds, `32` vehs, `10` steam, `2` drones)**: **`59.0–60.0 FPS`**, `421–442` draw calls, `51,676–53,568` primitives, **`102.5 MB` static RAM** (vs Phase 11 `60.0 FPS`, `360` draw calls, `104.5 MB` RAM).
  - **High Density (`84` peds, `44` vehs, `14` steam, `2` drones)**: **`60.0 FPS`**, `419–440` draw calls, `51,244–53,136` primitives, **`102.5 MB` static RAM** (vs Phase 11 `58.0 FPS`, `341` draw calls, `104.5 MB` RAM).
  - **24-Building Heavy Stress Static RAM**: **`226.1 MB`** (down `-2.8 MB` vs Phase 11's `228.9 MB`).
  - **Inspector Right-Edge Bounds**: `pos_x=1258.0, width=330.0, right=1588.0 / 1600.0 (within_bounds=true)`.
- **Visual Captures Inspected (8 × 1600x900)**: Main Menu skyline, Neon Quarter Retail/Bistro, Harbor Industrial Factories/Piers, Midtown Plaza Dusk Entertainment/Hotel, Apex Tech Spire Corporate HQ/Bank/Tech HQ, Central Plaza Roundabout Traffic & Pedestrians close-up, Full City Daytime, and Full City Nighttime.

---

## Phase 13 — Complete City Architecture & Environmental Expansion (Completed)
- **Date**: 2026-12-08
- **Branch**: `feat/phase-13-city-expansion` (branched cleanly from Phase 12 commit `c0b7554`; `main` and `feat/phase-12-blender-asset-pipeline` preserved untouched).
- **Dual-MCP Status**:
  - **Blender MCP (`blender`)**: Live on `127.0.0.1:9876` (**Blender 5.2.3 LTS**, native addon v2.3). Used `get_addon_status`, `get_scene_info`, `execute_blender_code`, and `look` for all 10 new `.glb` assets and updated `tools/blender/neon_nexus_master_assets.blend` (`408.9 KB`).
  - **Godot MCP Toolkit (`godot-mcp-toolkit`)**: Confirmed `PID 24676` editor plugin listening on `127.0.0.1:6551` while `.mcp.json` targets `127.0.0.1:6550` (`CONNECT_FAILED`). Preserved `.mcp.json` and `PID 24676` untouched per policy; executed all `.glb` imports (`31/31`, `0` errors), QA tests, benchmarks, and 1600×900 captures via local **Godot 4.7.2-stable CLI**.

### Assets Authored & Integrated (10 New `.glb`s -> 31 Total, 0 Bitmap Textures)
1. **Completed Building Library (`assets/3d/buildings/`, 10/10 Categories, 23/23 Businesses)**:
   - `bldg_warehouse.glb` (`2,548` tris, `5` mats): 3 roll-up loading bays, dock overhang, Lv1/Lv2 rooftop drone pads, Lv3 robotic sorting tower + animated `Tier3_ActivityRotor` scanner, Lv4 elevated twin overhead gantry arches, Lv5 catwalk + logistics command spire.
   - `bldg_industrial_farm.glb` (`2,576` tris, `6` mats): Ribbed opaque reflective glass greenhouses (zero real-time alpha transparency), stepped emerald foliage grow shelves, nutrient reservoir silo, and Lv5 faceted botanical bio-dome.
   - `bldg_residential.glb` (`1,736` tris, `7` mats): Staggered asymmetrical eco-apartments, recessed warm balconies, lush greenery planters, vertical stair-core glazing, and Lv5 sky-garden penthouse pavilion.
2. **Harbor & Industrial Environment Expansion (`assets/3d/environment/`)**:
   - `prop_harbor_crane.glb` (`1,036` tris, `5` mats): A-frame Ship-to-Shore gantry cranes with water-reaching booms, glass operator cabs, suspended spreaders, and night-scaled beacons on both northern piers.
   - `prop_container_stacker.glb` (`444` tris, `5` mats): Heavy harbor reach-stackers parked parallel along the northern waterfront apron.
   - `prop_harbor_loading_equipment.glb` (`280` tris, `4` mats): Braced western Harbor floodlight & freight telemetry towers replacing boxy procedural masts.
   - Reused `prop_shipping_container.glb` with color/rotation variation for 3 additional northern waterfront container placements.
3. **MultiMesh-Batched Distant Skyline (`assets/3d/districts/`, 4 Non-Interactive Archetypes)**:
   - `skyline_apex_spire.glb` (`140` tris), `skyline_midtown_tower.glb` (`120` tris), `skyline_residential_block.glb` (`132` tris), `skyline_industrial_complex.glb` (`156` tris) — exact `3` semantic materials each (`Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon`).
   - Replaced 88 individual procedural horizon boxes in `CityWorld._build_distant_skyline` with **4 `MultiMeshInstance3D` batches** (`48` district-matched silhouettes around the bay with subtle O(1) day/night emissive scaling and `0` physics bodies), preserving full procedural fallback.

### Defects Caught & Fixed During QA
1. **Skyline Material Slot Hygiene (Stage 4)**: `nn.neon_collar` defaulted to `Mat_Neon` on `skyline_apex_spire` and `skyline_residential_block`; standardized both to `Mat_PropNeon` so all 4 skyline archetypes use exact 3-material `Mat_Prop*` slots.
2. **Warehouse Lv4 Height Progression (Test 16 Failure)**: Tier 4 gantry crossbeams (`7.54 m`) initially sat below Tier 3's `8.17 m` radar mast; raised Tier 4 overhead gantries to `8.85 m` and seated Tier 5 atop `8.84 -> 12.69 m`, bringing QA to **19 / 19 PASS**.
3. **Harbor Apron Clearance & Bay Shipping Channel (Visual QA)**: Repositioned apron reach-stackers parallel to the seawall (`(-28.4, -37.9)` and `(-9.6, -38.1)`) away from perimeter trees and seawall trim, and widened distant skyline bay channel clearance (`dist_min = 68–72 m`) so Harbor piers have wide open water while the Apex skyline frames prominently at dusk.

### Phase 13 Verification & Performance Benchmarks (Intel Iris Xe, GL Compatibility, 1600×900)
- **Automated QA (`tests/qa_verifier.gd` via portable `tests/phase13_visual_runner.tscn`)**: **`19 / 19` PASS** (`0` failures, `0` skipped, `EXIT=0`), covering all 23 businesses, Harbor bounds, skyline non-interactivity, day/night emission, and bit-for-bit fallback economy parity.
- **Steady-State Living City Benchmarks (16 Multi-Tier All-Blender Buildings, 27 Custom Props, 4 Skyline Batches)**:
  - **Default Gameplay Camera (`zoom = 42 m`)**: Low `45.0 FPS` (`760` draw calls, `102.8 MB`), Medium **`58.0 FPS`** (`760` draw calls, `75,688` tris, **`101.6 MB` RAM**), High **`57.0 FPS`** (`771` draw calls, `76,238` tris, **`102.4 MB` RAM**).
  - **Zoomed-In District View (`zoom = 34 m`)**: Medium **`59.0 FPS`** (`476` draw calls, `57,980` tris, `101.7 MB`), High **`59.0 FPS`** (`473` draw calls, `57,536` tris, `101.2 MB`).
  - **Full-Island Wide Panorama (`zoom = 58 m`)**: Low `55.0 FPS`, Medium `55.0 FPS` (`901` draw calls, `101.7 MB`), High `58.0 FPS` (`931` draw calls, `102.5 MB`).
  - **24-Building Heavy Stress Load**: **`228.8 MB` static RAM** (`0` import or runtime errors).
- **Visual QA Captures Inspected (8 × 1600×900)**: Warehouse Lv1–5 + Ghost, Industrial Farm Lv1–5 + Ghost, Residential Lv1–5 + Ghost, Harbor Crane & Terminal close-up, Full Harbor District, Apex Tech Spire & Distant Skyline Dusk, Full City Daytime, Full City Nighttime.

---

## Phase 14 — Performance Optimization & Technical Readiness (Completed)
- **Date**: 2026-12-08
- **Branch**: `feat/phase-14-performance-optimization` (branched cleanly from Phase 13 commit `347485d`; `main` and all prior phase branches preserved untouched).
- **Repeatable Harness**: Added portable [`tests/phase14_benchmark_runner.gd`](tests/phase14_benchmark_runner.gd) / [`tests/phase14_benchmark_runner.tscn`](tests/phase14_benchmark_runner.tscn) supporting `PHASE14_MODE=benchmark|visual|qa` with `GODOT_MCP_RUNTIME=0`.

### Optimizations Implemented
1. **Cached Static Building Tier Merging (`scripts/buildings/building_mesh_builder.gd`, `scripts/core/asset_registry.gd`)**:
   - Merged static visible tiers of each `(arch_style, level)` custom Blender building into 1 cached `ArrayMesh` grouped by canonical semantic material slot (`_merged_bldg_cache`), reducing Lv5 buildings from `20–26` surfaces & `5–7` nodes down to `5–6` surfaces & `1` node while keeping independent per-business colors via `set_surface_override_material()`.
   - Kept `ActivityRotor` (`visibility_range_end = 82 m`) and Lv5 `HoloRotor` (`115 m`) independent; added cached `TorusMesh` reuse and `set_night_factor()` `0.005` change guard.
2. **Idle Process Removal & Floating Badge Culling (`scripts/buildings/building_instance.gd`)**:
   - Disabled idle `_process()` callbacks when no rotor is present, distance-culled `LevelBadge` (`74 m`) and `StatusBadge` (`96 m`), and reused cached `TorusMesh` rings for build/upgrade bursts.
3. **Single-Mesh Plot Grid, MultiMesh Environment Batching & Sky Throttling (`scripts/city/city_world.gd`)**:
   - Merged 4 border strips per interactive plot into 1 shared `ArrayMesh` (`192 -> 48` nodes), shared 1 pad `BoxMesh`, disabled shadow casting on flat pads & border frames (`~240` shadow draw calls removed), and replaced 96 unique per-plot materials with cached opaque glowing materials (removing alpha-sorting overhead).
   - Batched seawall trim (`4->1`), asphalt roads (`6->1`), boulevard lane strips (`32->2`), crosswalks (`16->2`), harbor piers (`2->1`), gantry cranes (`2->1`), vertex-colored shipping containers (`7->1`), container stackers (`2->1`), floodlights (`2->1`), benches (`2->1`), holo-kiosks (`2->1`), and transit shelters (`2->1`), plus added `_prepared_prop_cache` mesh deduplication while preserving all procedural fallbacks.
   - Throttled `_update_day_night_lighting()` (`>= 0.16 h` threshold) to eliminate 20 Hz `ProceduralSkyMaterial` shader mutations.
4. **Authentic Low / Medium / High Quality Presets (`scripts/city/city_world.gd`, `scripts/city/living_city_sim.gd`)**:
   - Implemented `_apply_quality_preset()` scaling directional shadow range (`76 / 112 / 135 m`), bloom post-processing (`OFF / 0.24 / 0.28`), distant skyline visible instance ratio (`60% / 85% / 100%`), detail-prop & plot-tag LOD distances, Living City crowd counts, and Low-mode 30 Hz alternating-frame pedestrian matrix updates with accumulated `dt`.

### Verified Before vs. After Performance Benchmarks (Intel Iris Xe, GL Compatibility, 1600×900)
- **Draw Calls**: Default `42 m`: `757 -> 377 (Low) / 403 (Med/High)` (**`-50.2% / -46.8%`**); Wide `58 m`: `937 / 913 / 913 -> 471 / 484 / 488` (**`-49.7% / -47.0% / -46.5%`**); 24-Building Stress Default/Wide: `955 / 1,042 -> 511 / 546` (**`-46.5% / -47.6%`**).
- **Frame Rate & Frame Pacing**: 24-building Wide stress improved `53.6 -> 58.4 FPS` (`18.60 -> 17.20 ms`, **`+9.0%`**); Default Med/High 1% Low FPS jumped `37.4 -> 56.7 FPS` (**`+51.6%`**) and `37.9 -> 55.0 FPS` (**`+45.1%`**); 24-building Default stress 1% Low FPS jumped `23.6 -> 35.5 FPS` (**`+50.4%`**).
- **Scene Graph & Reload Stability**: Active scene nodes dropped `908 -> 614` (**`-32.4%`**); loaded objects dropped `3,852 -> 3,271` (**`-15.1%`**); static/peak RAM dropped `-1.9 / -2.0 MB` with **`0` orphans** across 3 consecutive full `game_main.tscn` reload cycles.

### Regression QA, MCP Audit, Visual QA & Windows Standalone Build
- **Automated QA (`tests/qa_verifier.gd`)**: Expanded from 19 to **`22 / 22` PASS** (`0` failures, `0` skipped, `EXIT=0`) adding Tests 20–22 (merged mesh cache & material isolation, batched world & Low/Med/High preset scaling, and 48-hour economy determinism across quality presets & settings round-trip).
- **Godot MCP Port Audit (`docs/PHASE_14_MCP_STATUS.md`)**: Verified live Godot Editor plugin listening on `127.0.0.1:6551` while `%APPDATA%\godot-mcp-toolkit\projects.json` held `"port": -1` (causing `@npgamedev/godot-mcp-server@1.1.2` to fall back to `6550`); kept `.mcp.json` in Scanned Mode and adopted `GODOT_MCP_RUNTIME=0` for all headless runs.
- **Windows Standalone Build (`docs/PHASE_14_WINDOWS_BUILD_REPORT.md`)**: Installed & CRC32-verified official Godot `4.7.2-stable` Windows x86_64 templates; updated `export_presets.cfg` and `.gitignore` (`/builds/`); exported `builds/windows/NeonNexus.exe` (`104.08 MB`) + `NeonNexus.pck` (`1.07 MB`) with `0` errors and verified live 300-frame GPU launch (`EXIT=0`, `340.6 MB` working set, `0` script/asset errors).
- **Visual QA (`12 / 12` Captures Inspected)**: District/Default/Wide Day & Night, Harbor close-up, Distant Skyline Dusk, Low/Med/High density progression, and Lv2–Lv5 upgrade tiers — zero visual regressions.
- **Documentation Added**: `docs/PHASE_14_BASELINE_AUDIT.md`, `docs/PHASE_14_PERFORMANCE_FINDINGS.md`, `docs/PHASE_14_MCP_STATUS.md`, `docs/PHASE_14_WINDOWS_BUILD_REPORT.md`, `docs/PHASE_14_PERFORMANCE_REPORT.md`, and `docs/PHASE_14_FINAL_REPORT.md`.

---

## Phase 15 — Gameplay Depth, Business Management & Progression Systems (Completed)
- **Date**: 2026-12-08
- **Branch**: `feat/phase-15-gameplay-progression` (branched cleanly from verified Phase 14 commit `ea1884f`; `main` and Phases 12–14 branches preserved untouched).

### Gameplay & Architecture Expansions (Reusing Existing Managers)
1. **Business Operations & Plain-Language Diagnostics (`game_state.gd`, `economy_config.gd`, `economy_manager.gd`, `building_instance.gd`)**:
   - Added persisted per-building `is_open` toggle (`set_building_open()`: paused buildings incur `35%` standby maintenance, `0` revenue/stock/RP, `0` macro synergy, and display a 3D `PAUSED` badge) and `pricing_tier` (`Budget / Standard / Premium` trading demand vs. unit margin).
   - Added real service capacity utilization (`1.15x` flex ceiling), `demand_satisfaction`, `0–100` Business Health Score & Grade, and actionable root-cause `issues` / `diagnosis` text.
2. **Employee Role Specialization & Strict Assignment Guards (`game_state.gd`, `economy_config.gd`, `economy_manager.gd`)**:
   - Connected all 8 employee `ROLES` to bounded sector match bonuses (`+12%` sector match, `+8%` universal `Shift Manager`, capped at `2.00` productivity).
   - Hardened `assign_employee(emp_id, plot_id) -> bool` and `hire_candidate()` to validate building existence, prevent duplicate assignments, and enforce peak staffing capacity.
3. **Local Saturation, District Stage Gates & Simulation-Clock R&D (`business_catalog.gd`, `game_state.gd`, `progression_manager.gd`, `economy_manager.gd`)**:
   - Added local same-type district saturation (`-6%` per duplicate beyond 2, capped `-18%`), Stage `1/2/3/4` district unlock requirements (`can_unlock_district()`, `get_district_summary()`), and simulation-clock timed research (`start_research()`, `cancel_active_research()` with `75%` Cash / `100%` RP refund, Lab speed `1.0x–1.75x`, ticked in `_process_hour_tick()`).
4. **Deterministic 4-Rival Competition, Multi-Criteria Progression & Save `v2` (`game_state.gd`, `progression_manager.gd`, `save_manager.gd`)**:
   - Added `Nova Horizon Tech` (Technology) alongside `Apex Retail Group`, `Vanguard Logistics`, and `Helios Capital Corp` with strategy profiles, discrete presence tiers (`Steady / Expanding / Dominant`), 100% deterministic logistic growth, Player Market Share bars, bounded sector demand pressure, and `rival_feed` headlines.
   - Upgraded Stages 2–6 to multi-criteria progression (`valuation + businesses + profitability + categories + districts + research + acquisitions`), expanded objectives to `18`, added `progression_history`, and bumped `SaveManager.SAVE_VERSION = 2` with non-destructive `v1 -> v2` migration and pre-mutation corruption validation.
5. **UI & Visual QA (`inspector_panel.gd`, `management_panels.gd`, `game_hud.gd`)**:
   - Upgraded Inspector with Operational Diagnostics, Open/Pause, Budget/Standard/Premium pricing, capacity/demand/rival/saturation metrics, and role-match tags; upgraded Management Drawer with multi-criteria stage checklist, district plot/revenue telemetry, Business Portfolio filters/sort, Employee payroll/specialist indicators, Research active progress banner + confirmations, Rival Market Share & buyout confirmations, and Milestone History; added live Research `%` dock indicator in `GameHUD`.
   - Visual QA caught & fixed an unwrapped `Next Stage` label clipping `Close [Esc]` in Overview; all **7 / 7** captures (`tests/phase15_ui_visual_runner.tscn`) re-verified clean.

### Verification Results
- **Automated QA (`tests/qa_verifier.gd`)**: **`30 / 30` PASS** (`0` failed, `0` skipped, `EXIT=0`) — all 22 preserved Phase 10–14 tests + 8 new Phase 15 tests (including Save `v1 -> v2` migration, corruption guard, and 30-day / 720-hour determinism).
- **Performance Regression Check (`tests/phase14_benchmark_runner.tscn`, Intel Iris Xe, 1600×900)**: Zero draw-call regression across all 9 standard camera×density cells (`344/353/361` District, `377/403/403` Default, `471/484/488` Wide), `59.2 FPS` steady Default Low/Med/High, `58.5 / 57.7 FPS` 24-building stress, and `0` orphans across 3 scene reload cycles.
- **Documentation Added**: `docs/PHASE_15_ARCHITECTURE_AUDIT.md`, `docs/PHASE_15_GAMEPLAY_DESIGN.md`, `docs/PHASE_15_ECONOMY_MODEL.md`, `docs/PHASE_15_SAVE_COMPATIBILITY.md`, `docs/PHASE_15_QA_REPORT.md`, and `docs/PHASE_15_FINAL_REPORT.md`.

---

## Consolidated Phase 15 — Gameplay Progression, Mobile Adaptation & Cross-Platform Release (Completed)
- **Date**: 2026-12-08
- **Starting Baseline**: Branch `feat/phase-15-gameplay-progression` (`2ae1f3f`), preserving all historical branches (`main` `d69518e`, Phases 10–15) and the user-owned uncommitted edit in `scripts/ui/main_menu.gd`.
- **Consolidated Branch**: `feat/phase-15-cross-platform-expansion` (not merged to `main`).

### Cross-Platform & Mobile Implementation
1. **Shared Cross-Platform Architecture (`scripts/core/platform_manager.gd`, `project.godot`)**:
   - Created `PlatformManager` autoload centralizing Windows/Android/iOS-ready platform detection, touchscreen/mouse capabilities, dynamic `content_scale_size` (`480x854` Portrait, `1280x720` Mobile Landscape, `1600x900` Desktop), safe-area display cutout insets, and Android OS lifecycle notifications (`pause`/`resume`/`focus`/`back`).
   - Enabled `display/window/handheld/orientation=6` (`sensor` -> Android `FULL_USER (13)`), `input_devices/pointing/emulate_mouse_from_touch=true`, and `rendering/textures/vram_compression/import_etc2_astc=true`.
2. **Touchscreen Camera, Selection & Placement (`scripts/camera/city_camera.gd`, `scripts/city/city_world.gd`, `scripts/core/game_main.gd`)**:
   - Added 1-finger drag pan (`12 px` deadzone, bounded clamping), 2-finger pinch zoom (`[18, 82]`), gentle 2-finger twist orbit, and gesture-end tap guards while filtering `InputEvent.DEVICE_ID_EMULATION` so PC mouse/keyboard behavior stays untouched.
   - Implemented hover-free touch selection, empty-space deselection, and touch preview-then-confirm construction (holographic ghost + `CONFIRM` pad highlight + HUD **Confirm Build / Cancel** banner + `250 ms` anti-double-tap guard).
3. **Responsive Portrait & Landscape UI (`game_hud.gd`, `inspector_panel.gd`, `management_panels.gd`, `toast_manager.gd`, `ui_theme.gd`, `main_menu_responsive.gd`, `main_menu.tscn`)**:
   - Delivered a dedicated Portrait interface (compact 2-row Top HUD, swipeable bottom navigation bar, full-width bottom-sheet Inspector mutually exclusive with full-width scrollable Management Sheets, stacked cards, `>= 44–46 px` touch targets) alongside Landscape side-by-side panels and touch camera controls.
   - Attached non-invasive `ResponsiveAdapter` (`scripts/ui/main_menu_responsive.gd`) in `scenes/menus/main_menu.tscn` so `scripts/ui/main_menu.gd` remained 100% untouched.
4. **Mobile Graphics Presets, Lifecycle, Audio Hardening & Atomic Saves (`city_world.gd`, `living_city_sim.gd`, `audio_manager.gd`, `procedural_audio.gd`, `economy_manager.gd`, `save_manager.gd`)**:
   - Added Mobile Low/Med/High rendering presets cutting draw calls `-22%..-28%` and triangles `-39%..-51%` on Mobile Low while preserving bit-for-bit identical economy math.
   - Added atomic temp-file saving (`*.tmp` verification + rename + `.bak` fallback), silent lifecycle pause autosave, `0.15 s` resume delta clamp (preventing duplicate ticks / unearned offline cash), and audio pause/resume.
   - **Real Android Emulator Bug Fixes**: Fixed native Android `AudioTrack` `SIGSEGV` (`SEGV_ACCERR`) during looped WAV resampling by padding 16 silent trailing samples and setting `loop_end = valid_samples - 8`, deferred lightweight mobile loop synthesis for faster startup, and updated `orientation=4 -> 6` to unlock full Portrait + Landscape rotation.
5. **Android Export & Live Android 16 Emulator Verification (`export_presets.cfg`, `docs/PHASE_15_ANDROID_EXPORT.md`)**:
   - Installed & CRC32-verified official Godot `4.7.2-stable` Android templates (`android_debug.apk`, `android_release.apk`), configured Android Debug APK, Release APK, and Release AAB presets (zero private keys committed), and exported `builds/android/NeonNexus-debug.apk` (`55.5 MB`, `apksigner` v2+v3 verified, `arm64-v8a` + `x86_64`, zero unnecessary permissions).
   - Installed and verified live on **Android 16 (`1080x2400` / `2400x1080`) Emulator** (`Medium_Phone_API_36.1`): launch, `New Empire`, tap-select plot, atomic save (`files/saves/empire_save.json`), live Portrait↔Landscape rotation, background/resume, and force-close/relaunch all succeeded cleanly. Physical ARM64 Android smartphone testing and production Play Store signing remain pre-launch release milestones; future iOS support is architected via `PlatformManager.is_ios()` pending macOS/Xcode tooling.

### Verification Summary
- **Automated QA (`tests/qa_verifier.gd`)**: **`36 / 36` PASS** (`0` failures, `EXIT=0`, `37 s`).
- **Responsive Visual QA (`tests/phase15_responsive_visual_runner.tscn`)**: **`15 / 15` captures inspected** across 9:16, 9:20, 16:9, 20:9, and 1600×900 Desktop (`overflow_failures=0`).
- **Performance & PC Regression**: Locked `60.0 FPS` at 1600×900 (`0` reload orphans), freshly re-exported `builds/windows/NeonNexus.exe` (`EXIT=0`).
- **Documentation Added/Updated**: `docs/PHASE_15_CONSOLIDATED_AUDIT.md`, `docs/PHASE_15_GAMEPLAY_VALIDATION.md`, `docs/PHASE_15_CROSS_PLATFORM_ARCHITECTURE.md`, `docs/PHASE_15_TOUCH_CONTROLS.md`, `docs/PHASE_15_RESPONSIVE_UI.md`, `docs/PHASE_15_ANDROID_EXPORT.md`, `docs/PHASE_15_PERFORMANCE_REPORT.md`, `docs/PHASE_15_QA_REPORT.md`, `docs/PHASE_15_FINAL_REPORT.md`, plus `README.md`, `ROADMAP.md`, and `DEVELOPMENT_LOG.md`.

---

## Godot Export Configuration — Windows & Android (Completed)
- **Date**: 2026-12-08
- **Starting Baseline**: Branch `feat/phase-15-cross-platform-expansion` (`af2788c`), preserving all historical branches (`main` `d69518e`, Phases 10–15) and user-owned `scripts/ui/main_menu.gd` untouched.
- **Branch**: `feat/export-windows-android` (not merged to `main`).

### Environment, Templates & Preset Standardization
1. **Stage 1 Audit (`docs/EXPORT_ENVIRONMENT_AUDIT.md`)**:
   - Audited Godot `4.7.2.stable.official.ed1daf0bf`, Windows 11 x64 (`111.5 GB` free), OpenJDK `21.0.8` LTS, Android SDK (`platforms/android-36`, `build-tools/36.1.0`, `platform-tools`, `cmdline-tools/latest`, AVD `Medium_Phone_API_36.1`), local debug keystores, and Godot `editor_settings-4.7.tres`.
   - Caught a running Godot GUI Editor instance (`PID 24676`) holding stale in-memory `export_presets.cfg` and documented reopening the project to keep Editor state synchronized.
2. **Official Templates & Gradle Build Template**:
   - Verified exact `4.7.2.stable` Windows & Android templates (`windows_debug/release_x86_64*.exe`, `android_debug.apk`, `android_release.apk`), downloaded and CRC32-verified official `android_source.zip` (`214,418,211 B`), and installed `res://android/build/` (Gradle `8.11.1`, AGP `8.6.1`, Kotlin `2.1.21`, `compileSdk 36`, `minSdk 24`, `targetSdk 36`, git-ignored via `/android/`).
3. **5-Preset Native `export_presets.cfg` & Repeatable Scripts (`tools/export_build.ps1` + 5 `.bat` wrappers)**:
   - Standardized `Windows Desktop (Debug)`, `Windows Desktop (Release)`, `Android Debug APK`, `Android Release APK`, and `Android Release AAB` with zero committed keystore credentials/passwords and clean `exclude_filter` (retaining `addons/godot_mcp_toolkit/*` for the export-safe `MCPRuntimeServer` autoload).
   - Fixed a real Godot 4.7.2 validation bug (`gradle_build/compress_native_libraries=true` is invalid on non-Gradle `Android Release APK`), added fail-fast release signing guards in `tools/export_build.ps1` (preventing unsigned partial release APKs), and added `-Dorg.gradle.daemon=false` so headless CLI Gradle builds terminate cleanly.

### Verified Build, Audit & Regression Results
- **Windows Debug (`tools\export_windows_debug.bat`)**: **PASS** (`builds/windows/debug/NeonNexus.exe` `103,042,560 B`, `NeonNexus.console.exe` `56,832 B`, `NeonNexus.pck` `1,199,940 B`, standalone headless launch `0` errors).
- **Windows Release (`tools\export_windows_release.bat`)**: **PASS** (`builds/windows/release/NeonNexus.exe` `109,134,336 B`, `NeonNexus.pck` `1,199,940 B`, GUI-only, verified headless + live GPU windowed OpenGL 3.3 launch directly from export directory with `0` errors).
- **Android Debug APK (`tools\export_android_debug.bat`)**: **PASS** (`builds/android/debug/NeonNexus-debug.apk` `58,202,518 B`, `apksigner` v2+v3 verified, `aapt2` verified `com.neonnexus.billionairecity`, `minSdk 24`, `targetSdk 36`, `arm64-v8a` + `x86_64`, `screenOrientation=13` Portrait+Landscape, `0` unnecessary permissions).
- **Android 16 Emulator Validation (`Medium_Phone_API_36.1`, API 36)**: **PASS** (`INSTALL_EXIT=0`, Main Menu launch, `New Empire`, tap selection, Portrait↔Landscape rotation, `files/saves/empire_save.json` `3,041 B` persistence, background/resume, cold force-close/relaunch, `ERROR_COUNT=0`).
- **Android Gradle AAB Pipeline Verification**: **PASS** (`builds/android/debug/NeonNexus-debug-verify.aab` `58,094,233 B`, `AAB_EXIT=0`, `BundleConfig.pb`, merged manifest `minSdk 24` / `targetSdk 36` / `screenOrientation="fullUser"`, `arm64-v8a` + `x86_64` `.so` libs, `144` assets in `assetPackInstallTime`, `31/31` `.glb.import`, `0` leaks). Production-signed Release APK & Release AAB remain honestly blocked only on user-supplied production upload keystore credentials.
- **Packed Resource Audits & Regression QA**: `0` dev/test/doc/secret leaks in both `.pck` (`142` files, `31/31` `.glb.import`) and `.apk`/`.aab`; **`36 / 36` QA tests PASS** (`QA_EXIT=0`, `34 s`), zero gameplay scripts modified.
- **Documentation Added/Updated**: `docs/EXPORT_ENVIRONMENT_AUDIT.md`, `docs/WINDOWS_EXPORT_GUIDE.md`, `docs/ANDROID_EXPORT_GUIDE.md`, `docs/ANDROID_SIGNING_GUIDE.md`, `docs/EXPORT_BUILD_WORKFLOW.md`, `README.md`, `ROADMAP.md`, and `DEVELOPMENT_LOG.md`.

---

## v1.0.0 GitHub Release Engineering & Distribution (Published)
- **Date**: 2026-12-08
- **Starting Baseline**: `main` at `b116982` (`Merge pull request #3 from HeavenLouisseC/feat/export-windows-android`, preserving all prior phase branches and user-owned `scripts/ui/main_menu.gd` untouched).
- **Release Branch**: `release/v1.0.0` merged into `main` via PR; tagged `v1.0.0`.
- **Stage 1 Audit (`docs/GITHUB_RELEASE_AUDIT.md`)**: Verified private GitHub repo `HeavenLouisseC/NeonNexus`, `0` prior tags/releases, clean MIT licensing across project (`LICENSE`), Godot `4.7.2-stable`, Jolt Physics, and `addons/godot_mcp_toolkit` v1.1.2, and 100% original Blender/procedural assets.
- **Stage 3 Fresh Re-Verification**: Re-exported & standalone live-GPU tested Windows Release (`WIN_REL_EXIT=0`, `WIN_GPU_EXITED=True EXIT_CODE=0`), re-exported & `apksigner`/`aapt2` verified Android Debug APK (`v2=true`, `v3=true`, `minSdk 24`, `targetSdk 36`, `FULL_USER`, `0` extra permissions), confirmed fail-fast production signing guards, and passed **`36 / 36` QA tests** (`QA_EXIT=0`).
- **Stage 4 Distribution Packaging (`/release/` added to `.gitignore`)**: Built `release/v1.0.0/NeonNexus-Windows-x64-v1.0.0.zip` (`39,173,421 B`, `5` clean files; embedded `.pck` audited `GDPC v4`, `142` files, `31/31` `.glb.import`, `0` leaks; isolated `%TEMP%` standalone launch `EXIT_CODE=0`), included verified debug-signed `release/v1.0.0/NeonNexus-Android-Debug-v1.0.0.apk` (`58,202,518 B`, explicitly labeled as a Development/Testing Build per user authorization), and generated `release/v1.0.0/SHA256SUMS.txt`. Production-signed Android APK/AAB packages remain withheld/BLOCKED pending production upload keystore and physical ARM64 smartphone QA.
- **Stage 5–7 Documentation, Screenshots & CI**: Captured & visually verified `8` genuine live OpenGL 3.3 screenshots under `docs/releases/screenshots/`, authored `docs/releases/v1.0.0.md`, `docs/releases/WINDOWS_INSTALLATION.md`, `docs/releases/ANDROID_INSTALLATION.md`, upgraded `README.md`, and added `.github/workflows/release-validation.yml` and `.github/workflows/release.yml`.






