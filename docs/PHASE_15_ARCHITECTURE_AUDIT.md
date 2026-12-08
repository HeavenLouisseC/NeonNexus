# NEON NEXUS — Phase 15 Architecture Audit

## 1. Git Baseline & Branch Safety

- **Verified Phase 14 Commit**: `ea1884f` (`perf(rendering): optimize city performance and prepare Windows release`) on `feat/phase-14-performance-optimization`.
- **Preserved Milestones**:
  - `main`: `d69518e` (Phases 0–11)
  - `feat/phase-12-blender-asset-pipeline`: `c0b7554`
  - `feat/phase-13-city-expansion`: `347485d`
  - `feat/phase-14-performance-optimization`: `ea1884f`
- **Active Phase 15 Branch**: `feat/phase-15-gameplay-progression` created directly from `ea1884f` with a clean working tree (`0` uncommitted changes).

---

## 2. Existing Gameplay Architecture Inventory

All gameplay systems run through 6 strictly acyclic Godot Autoload singletons (`project.godot`) plus modular scene/UI controllers:

| Subsystem | Primary File(s) | Existing Responsibilities & Public Interface |
|---|---|---|
| **Catalog & Data Definitions** | `scripts/core/business_catalog.gd`, `scripts/buildings/business_definition.gd` | Data-driven registry of all **23 businesses** across 7 categories (`Retail`, `Food`, `Industrial`, `Entertainment`, `Technology`, `Financial`, `Civic`), 4 districts (`DISTRICTS`), 6 stages (`STAGES`), plus auto-loading of custom `.tres` definitions from `res://resources/businesses/`. |
| **Central State & Event Bus** | `scripts/core/game_state.gd` | Owns mutable empire state (`cash`, `loan_balance`, `day`, `hour`, `sim_speed`, `current_stage`, `research_points`, `unlocked_districts`, `plots[48]`, `buildings`, `employees`, `candidates`, `unlocked_research`, `completed_objectives`, `claimed_objectives`, `unlocked_achievements`, `daily_history`, `active_event`, `active_contracts`, `rivals`) and exposes 29 signals + mutation methods (`unlock_district`, `purchase_plot`, `can_construct_on_plot`, `construct_building`, `upgrade_building`, `demolish_building`, `hire_candidate`, `quick_hire_for_plot`, `assign_employee`, `unassign_one_from_plot`, `train_employee`, `fire_employee`, `take_loan`, `repay_loan`, `to_save_dict`, `from_save_dict`). |
| **Economy Simulation** | `scripts/economy/economy_config.gd`, `scripts/economy/economy_manager.gd` | Centralized balancing constants (`EconomyConfig`) and hourly/daily tick engine (`_process_hour_tick`, `_complete_day`, `compute_city_factors`, `calculate_building_financials`, `recalculate_snapshot`, `debug_simulate_hours`). Evaluates staffing efficiency, citywide supply-chain ratio, logistics bonus, automation floor, finance synergy, district bonuses, research multipliers, loan interest, and floating cash popups. |
| **Progression, R&D & Rivals** | `scripts/progression/progression_manager.gd` | Owns 16-node `research_catalog` (7 branches), 14-item `objectives_catalog`, 12-item `achievements_catalog`, 6 `MARKET_EVENTS`, `active_contracts` lifecycle, `rivals` daily valuation growth & buyout (`buyout_rival`), and stage promotion (`evaluate_all`). |
| **Save & Settings Persistence** | `scripts/saving/save_manager.gd`, `scripts/core/audio_manager.gd` | `SaveManager` (`SAVE_VERSION = 1`) persists JSON saves (`user://saves/empire_save.json`, `autosave.json`) with metadata reader and basic validation. `AudioManager` persists audio/visual/density settings in `user://settings.cfg`. |
| **3D World & Visuals** | `scripts/city/city_world.gd`, `scripts/city/living_city_sim.gd`, `scripts/buildings/building_instance.gd`, `scripts/buildings/building_mesh_builder.gd`, `scripts/core/asset_registry.gd` | Renders 48 optimized interactive plots, 31 cached Blender `.glb` assets with procedural fallbacks, MultiMesh environment/skyline/living city simulation, and Low/Med/High presets established in Phase 14. |
| **Commercial UI & HUD** | `scripts/ui/game_hud.gd`, `scripts/ui/inspector_panel.gd`, `scripts/ui/management_panels.gd`, `scripts/ui/finance_chart.gd`, `scripts/ui/toast_manager.gd`, `scripts/ui/ui_theme.gd` | Top status bar, 9-tab slide-over management drawer (`Overview`, `Build`, `Businesses`, `Employees`, `Economy`, `Research`, `Objectives`, `Stats`, `Settings`), right-side contextual `InspectorPanel`, custom 2D `FinanceChart`, onboarding checklist, celebration banners, and toasts. |
| **Automated QA & Benchmarks** | `tests/qa_verifier.gd`, `tests/phase14_benchmark_runner.gd` | 22-test deterministic QA suite + repeatable GPU benchmark & 12-view visual capture harness. |

---

## 3. Existing 23 Business Definitions Audit

All 23 business types are registered in `BusinessCatalog` with grounded Blender GLB assets (`10/10` architectural categories) and procedural fallbacks:
- **Retail (4)**: `convenience_store` (Stg 1), `supermarket` (Stg 2), `electronics_store` (Stg 3), `shopping_mall` (Stg 4).
- **Food & Hospitality (4)**: `coffee_shop` (Stg 1), `restaurant` (Stg 2), `fast_food_chain` (Stg 2), `hotel` (Stg 4, `+250` pop).
- **Industrial & Supply Chain (4)**: `farm` (Stg 2, `+35` supply), `food_factory` (Stg 3, `+75` supply), `manufacturing_plant` (Stg 3, `+110` supply), `warehouse` (Stg 3, `+45` supply, `+10%` logistics).
- **Entertainment (3)**: `arcade` (Stg 2, `+60` pop), `cinema` (Stg 3, `+120` pop), `entertainment_complex` (Stg 4, `+350` pop).
- **Technology (4)**: `research_lab` (Stg 3, `+12` RP), `software_company` (Stg 4, `+8` RP), `robotics_factory` (Stg 4, `+10` RP, `+90` supply, `+6%` auto), `tech_hq` (Stg 5, max 2, `+30` RP, `+5%` auto).
- **Financial (3)**: `bank` (Stg 4, `+5%` finance, `-0.25%` loan rate), `investment_firm` (Stg 5, max 3, `+9%` finance), `corporate_hq` (Stg 5, max 2, `+18%` finance, `+18` RP, `+500` pop).
- **Civic (1)**: `residential_tower` (Stg 1, `+180` pop, `+8` workforce cap).

---

## 4. Gap Analysis & Opportunities for Phase 15 Depth

Inspection of the actual codebase reveals strong foundations with **9 concrete gameplay depth gaps** that can be filled cleanly by extending existing managers without duplicating singletons:

1. **Business Operational Control & Diagnostics (`game_state.gd`, `economy_manager.gd`, `inspector_panel.gd`, `management_panels.gd`)**:
   - Individual businesses lack an **Open / Pause Operations** toggle (players must demolish a bleeding business rather than temporarily idling it to cut stock/maintenance overhead).
   - Businesses have no **Operating Strategy / Pricing Tier** (`Budget / Standard / Premium`) to respond strategically to high demand, low demand, or rival pressure.
   - `BusinessDefinition.production_capacity` is currently unused for customer service capacity vs. local demand; businesses lack a structured **Health Score & Plain-Language Root-Cause Diagnosis** explaining *why* a business is underperforming (e.g., staffing shortage, supply bottleneck, local saturation, rival pressure, or capacity cap).
   - The `Businesses` tab lacks portfolio summary stats, category filtering, sorting, and inline operational toggles.
2. **Employee Role Specialization & Assignment Validation (`game_state.gd`, `economy_manager.gd`, `management_panels.gd`)**:
   - Employee `role` (`Retail Associate`, `Hospitality Lead`, `Supply Analyst`, `Operations Tech`, `Systems Engineer`, `Finance Associate`, `Shift Manager`, `Automation Specialist`) is purely cosmetic and provides zero gameplay difference.
   - `GameState.assign_employee(emp_id, plot_id)` does not validate that `plot_id` exists in `GameState.buildings`, does not enforce `get_max_staff_for_plot(plot_id)`, and returns `void` instead of `bool`.
   - The `Employees` tab does not display total payroll burden, idle wage waste, or sector role-match benefits.
3. **Differentiated Customer Demand, Saturation & Capacity (`economy_manager.gd`, `economy_config.gd`)**:
   - Every business currently receives an identical flat citywide `demand_mult`. There is no per-sector demand curve, no district-level saturation feedback when stacking identical stores, no capacity-utilization metric (`Demand vs. Effective Capacity`), and no rival competitive demand pressure.
4. **Multi-Criteria Progression & History (`business_catalog.gd`, `progression_manager.gd`)**:
   - Stage promotion (`_evaluate_stage`) checks only `min_valuation` and `min_businesses` — ignoring sector diversity, district unlocks, research completion, and operational profitability.
   - No centralized progression checklist API (`get_stage_requirements_status()`) or persistent `progression_history` log exists.
5. **District Expansion Gating & Telemetry (`business_catalog.gd`, `game_state.gd`, `management_panels.gd`)**:
   - District unlocks check only cash (`min_stage` is not enforced or displayed), and district cards omit plot ownership/occupancy telemetry (`owned / occupied / available / total`) and district revenue totals.
6. **Simulation-Clock Research Progression (`progression_manager.gd`, `economy_manager.gd`, `management_panels.gd`)**:
   - Research currently has only `Locked / Available / Completed` states with instantaneous unlocking; there is no simulation-clock `In Progress` project state, duration progress bar, cancel/refund option, or high-cost confirmation safeguard.
   - `GameState.unlocked_research` lacks strict deduplication guards.
7. **Active Rival Profiles, Market Share & Determinism (`game_state.gd`, `progression_manager.gd`, `economy_manager.gd`)**:
   - The 3 rivals (`Apex Retail Group`, `Vanguard Logistics`, `Helios Capital Corp`) have no Technology-sector counterpart, no distinct strategic profiles, no visible market share vs. the player, and no competitive effect on customer demand.
   - Daily rival valuation growth currently calls `randf_range(0.7, 1.25)`, introducing non-determinism across identical runs.
8. **Objectives & Milestone Coverage (`progression_manager.gd`)**:
   - Existing 14 objectives omit category diversity, logistics-chain integration, role-matched staffing, and rival acquisition milestones.
9. **Save Compatibility & Pre-Mutation Validation (`save_manager.gd`, `game_state.gd`)**:
   - `SAVE_VERSION = 1` needs a clean `v1 -> v2` migration path for new Phase 15 fields (`is_open`, `pricing_tier`, `active_research`, `progression_history`, enriched rival profiles) while preserving 100% non-destructive loading of Phase 14 `v1` saves.
   - `GameState.from_save_dict()` currently calls `new_game(false)` *before* checking non-basic corruption (e.g., `NaN`/infinite cash or invalid array types), risking silent state reset on malformed files.

---

## 5. Overlapping Responsibilities & Performance-Sensitive Code Paths

- **No Duplicate Singletons Found**: Responsibility boundaries across `BusinessCatalog`, `GameState`, `EconomyManager`, `ProgressionManager`, `SaveManager`, and `AudioManager` are clean and should be preserved and extended in place.
- **Performance-Sensitive Paths to Protect**:
  - `EconomyManager._process()` runs per-frame only for clock accumulation; `recalculate_snapshot()` must remain strictly event-driven (`state_mutated`) and hourly (`_process_hour_tick`), **never** per-rendered-frame.
  - `CityWorld`, `BuildingMeshBuilder`, `BuildingInstance`, and `LivingCitySim` achieved 46–50% draw-call reductions in Phase 14; Phase 15 gameplay systems must add **zero** per-frame 3D allocations or draw calls.
  - `InspectorPanel` and `ManagementPanels` already throttle economy-driven redraws (`1.4 s` / `2.0 s` dirty timers) and skip redraws while mouse buttons are held; all new UI updates must follow the same throttled/signal-driven pattern.
- **Backward Compatibility Guardrails**:
  - Existing 22 QA tests (`tests/qa_verifier.gd`) call `unlock_research("lean_ops")` synchronously, test `convenience_store` 24h deterministic profit (`> $500`, `err < $15`), test unstaffed loss (`< $0`), test `helios_cap` 90-day cap (`$3.2M–$14.5M`), and test `SaveManager` double-load integrity. All Phase 15 extensions must preserve 100% compatibility with all 22 tests.
