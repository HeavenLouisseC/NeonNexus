# NEON NEXUS — Phase 15 Gameplay Design & Progression Architecture

## 1. Core Gameplay Loop

Phase 15 deepens the existing tycoon loop so every management decision propagates deterministically through operations, demand, staffing, supply chains, research, and rival competition:

1. **Monitor Capital & Cash Flow**: Track live cash, P&L margin, idle payroll, and debt interest.
2. **Analyze Market & District Opportunities**: Inspect district bonuses, plot availability, local saturation, and active rival pressure.
3. **Acquire Land & Unlock Districts**: Advance through empire stages to unlock Harbor Industrial, Midtown Plaza, and Apex Tech Spire.
4. **Construct, Operate & Optimize Businesses**: Toggle operations Open/Paused, tune `Budget / Standard / Premium` pricing strategy, and diagnose per-business health causes.
5. **Recruit, Match & Train Specialists**: Match employee specialty roles to business sectors for bounded productivity bonuses and train skills Lv 1–5.
6. **Balance Supply Chain & Demand**: Pair Farms, Factories, and Warehouses with Retail/Food outlets to remove bottlenecks and lower ingredient costs.
7. **Run Simulation-Clock R&D Projects**: Invest Cash + RP into timed technologies (accelerated by Research Labs) across 7 branches.
8. **Outcompete & Acquire Rivals**: Capture sector market share to reduce rival demand pressure, then execute hostile acquisitions to flip pressure into permanent sector multipliers.
9. **Complete Milestones & Advance Stages**: Satisfy multi-criteria stage requirements (valuation + businesses + sector diversity + districts + research + acquisitions) and reinvest profits.

---

## 2. Multi-Criteria Progression Model

Progression is centralized in `BusinessCatalog.STAGES` and evaluated exclusively by `ProgressionManager` (never hardcoded in UI scripts). Stages require operational breadth and sustainability rather than cash alone:

| Stage | Title | Valuation | Active Businesses | Additional Strategic Requirements | Major Unlocks |
| :---: | :--- | ---: | :---: | :--- | :--- |
| **1** | Startup Entrepreneur | `$0` | `0` | — | Convenience Store, Coffee Shop, Neon Residence, Neon Quarter |
| **2** | Local Business Owner | `$35,000` | `2` | `>= 1` profitable business | Supermarket, Bistro, Fast Food, Hydro Farm, Cyber Arcade, **Harbor Industrial** |
| **3** | Established Operator | `$180,000` | `5` | `>= 2` categories, `>= 2` unlocked districts | Electronics, Factories, Warehouse, Cinema, Research Lab, **Midtown Plaza** |
| **4** | Regional Entrepreneur | `$950,000` | `9` | `>= 3` categories, `>= 2` unlocked districts, `>= 2` technologies | Shopping Mall, Grand Hotel, Entertainment Complex, Software, Robotics, Bank, **Apex Tech Spire** |
| **5** | Business Magnate | `$6,000,000` | `14` | `>= 4` categories, `>= 3` unlocked districts, `>= 5` technologies | Technology HQ, Investment Firm, Corporate HQ |
| **6** | City Tycoon Legend | `$50,000,000` | `20` | `>= 5` categories, `>= 4` unlocked districts, `>= 8` technologies, `>= 1` rival acquired | Supreme Empire Prestige (`+18%` Citywide Demand) |

### Progression Public Interface (`ProgressionManager`)
- `get_stage_requirements_status(stage_num: int) -> Array[Dictionary]`: Structured checklist (`label`, `current`, `target`, `met`, `is_currency`) for UI and QA.
- `get_available_unlocks() -> Dictionary`: Current stage info, next stage unlock summary, newly available businesses & districts.
- `get_progression_summary() -> Dictionary`: Current stage, completion counts, unclaimed rewards, and recent `progression_history`.
- `record_progression_event(kind: String, title: String, detail: String)`: Appends day-stamped milestone records to `GameState.progression_history` (bounded at 40 entries, persisted in saves).

---

## 3. Business Operating Depth & Health Diagnostics

Every constructed business in `GameState.buildings[plot_id]` gains two persisted operational controls with backward-compatible defaults:

### 3.1 Open / Pause Operations (`is_open: bool`, default `true`)
- **Open (`true`)**: Normal revenue, variable stock costs, RP output, and citywide supply/logistics/automation/finance synergy contributions.
- **Paused (`false`)**:
  - `daily_revenue = 0.0`, `resource_cost = 0.0`, `rp_per_day = 0.0`.
  - Citywide synergy outputs (`supply_output`, `logistics_bonus`, `automation_bonus`, `finance_bonus`) pause while closed (preventing exploits where a closed warehouse grants free logistics).
  - Building maintenance drops to **35% standby upkeep** (`EconomyConfig.PAUSED_MAINTENANCE_MULT = 0.35`).
  - Property tax and assigned employee wages remain payable (prompting players to reassign idle workers).
  - Status displays `Paused` (and `PAUSED` badge in 3D).

### 3.2 Pricing & Operating Strategy (`pricing_tier: int`, default `1`)
| Tier | Name | Demand Multiplier | Margin Multiplier | Intended Strategic Use |
| :---: | :--- | :---: | :---: | :--- |
| `0` | **Budget** | `1.18x` (`+18%`) | `0.88x` (`-12%`) | Overcome low demand, saturation, or rival pressure when capacity is idle |
| `1` | **Standard** | `1.00x` | `1.00x` | Balanced default (100% parity with Phase 14 baseline) |
| `2` | **Premium** | `0.86x` (`-14%`) | `1.16x` (`+16%`) | Maximize margin when local demand exceeds service capacity or during boom events |

### 3.3 Health Score (`0–100`) & Root-Cause Explanations
Each business exposes:
- `health_score: int` (`0–100`), `health_grade: String` (`Excellent`, `Healthy`, `Strained`, `Critical`, `Paused`)
- `capacity_units`, `demand_units`, `capacity_utilization` (`0–100%`), `demand_satisfaction` (`0–100%`)
- `saturation_penalty`, `rival_pressure`, `role_match_count`, `role_match_bonus`
- `issues: Array[String]` and `diagnosis: String`: Specific actionable cause explanations (never vague labels), identifying staffing shortfalls, supply bottlenecks, local saturation, rival pressure, capacity ceilings, or negative margins.

---

## 4. Employee Specialization & Strict Validation

### 4.1 Role-to-Sector Specialization (`EconomyConfig.ROLE_SECTOR_MATCH`)
Existing employee roles become strategically meaningful with bounded bonuses:
- `Retail Associate` → `Retail` (`+12%` productivity)
- `Hospitality Lead` → `Food`, `Entertainment` (`+12%`)
- `Supply Analyst` → `Industrial`, `Retail` (`+12%`)
- `Operations Tech` → `Industrial`, `Civic` (`+12%`)
- `Systems Engineer` → `Technology` (`+12%`)
- `Finance Associate` → `Financial` (`+12%`)
- `Automation Specialist` → `Technology`, `Industrial` (`+12%`)
- `Shift Manager` → Universal (`+8%` in any sector)

Individual effective productivity is capped at `EconomyConfig.MAX_EMPLOYEE_PRODUCTIVITY = 2.00` to prevent runaway scaling.

### 4.2 Strict Assignment Guards (`GameState.assign_employee`)
- Returns `bool`.
- Rejects unknown `emp_id`, nonexistent `plot_id` (when non-empty), or target plots already at `get_max_staff_for_plot(plot_id)` (unless the employee is already assigned there).
- Prevents negative counts, duplicate assignments, and wage/assignment mismatches.

---

## 5. Differentiated Customer Demand, Saturation & Capacity

Per-business demand is bounded (`[0.55, 2.40]`), deterministic, and explainable:
- **City Base Demand**: Population scaling + marketing research + active market event + Stage 6 prestige.
- **Local Pricing Modifier**: `1.18` (Budget) / `1.00` (Standard) / `0.86` (Premium).
- **Local District Saturation Penalty**: `0%` for the first 2 identical businesses of the same `business_id` in the same district; `-6%` per additional duplicate beyond 2, capped at `-18%` (`EconomyConfig.SATURATION_MAX_PENALTY = 0.18`). Encourages portfolio diversity and expanding into new districts.
- **Rival Competitive Pressure**: Bounded sector demand penalty (`-2%` to `-11%`) exerted by an unacquired sector rival, shrinking as player sector market share grows and dropping to `0%` upon buyout.
- **Service Capacity Constraint**: Effective throughput scales with `minf(local_demand_factor, staff_eff * EconomyConfig.CAPACITY_FLEX_MULT)` (`1.15` flex ceiling), so high demand rewards upgrading capacity, training staff, or raising prices rather than generating unbounded income on a Lv1 unstaffed shop.

---

## 6. District Progression & Expansion Telemetry

Districts use documented `min_stage` gates alongside cash licensing fees:
- `neon_quarter`: Stage 1 (`$0`, starter)
- `harbor_industrial`: Stage 2 (`$25,000`, `+20%` Industrial)
- `midtown_commerce`: Stage 3 (`$110,000`, `+20%` Food & Entertainment)
- `apex_spire`: Stage 4 (`$450,000`, `+25%` Technology & Financial)

`GameState.can_unlock_district(did)` validates stage + funds + unlock state, and `GameState.get_district_summary(did)` supplies owned/occupied/available plot counts and district revenue/profit for the expansion UI.

---

## 7. Simulation-Clock Research Progression

- All 16 research technologies define `duration_hours` (`12 h` Tier 1, `24 h` Tier 2, `36 h` Tier 3).
- States: `locked`, `available`, `in_progress`, `completed`.
- `ProgressionManager.start_research(rid)` reserves Cash + RP and starts `GameState.active_research`, which advances strictly on `EconomyManager._process_hour_tick()` (`1.0 h` base + bounded Lab acceleration up to `1.75 h/hr`, never real-time timers).
- `ProgressionManager.cancel_active_research()` cleanly aborts in-progress research and refunds `75%` Cash and `100%` RP.
- `ProgressionManager.unlock_research(rid)` remains available for instant deterministic unlocks and test parity, deduplicating `unlocked_research`.
- UI adds a 2-click confirmation safeguard for expensive research (`>= $50,000` cash).

---

## 8. Rival Profiles, Deterministic Competition & Market Share

Four sector rivals compete deterministically:

| ID | Name | Sector | Strategic Profile | Base Valuation | Max Pressure | Buyout Bonus |
| :--- | :--- | :--- | :--- | ---: | :---: | :---: |
| `apex_retail` | Apex Retail Group | Retail | Low-Cost Volume | `$85,000` | `-9%` | `+15%` Retail |
| `vanguard_ind` | Vanguard Logistics | Industrial | Supply Consolidator | `$420,000` | `-8%` | `+18%` Industrial |
| `nova_tech` | Nova Horizon Tech | Technology | Innovation Pioneer | `$1,100,000` | `-9%` | `+20%` Technology |
| `helios_cap` | Helios Capital Corp | Financial | Premium Conglomerate | `$3,200,000` | `-11%` | `+22%` Financial |

- Daily growth uses a deterministic logistic curve (`EconomyConfig.RIVAL_MAX_VALUATION_MULT = 4.5`) with zero unseeded RNG.
- Sector market share (`Player Revenue / (Player Revenue + Rival Implied Revenue)`) dynamically reduces rival demand pressure as the player scales, and hostile acquisition (`1.15x` valuation, with 2-click UI confirmation) permanently eliminates pressure and unlocks the buyout bonus.
- Deterministic competitive milestones record updates into `GameState.rival_feed` (bounded at 12 entries).

---

## 9. Objectives, Milestones & Save Compatibility

- Preserves all 14 existing objectives & 12 achievements and adds 4 strategic Phase 15 objectives (`obj_diversify_3`, `obj_logistics_chain`, `obj_role_specialists`, `obj_rival_buyout` — `18` total).
- `SaveManager.SAVE_VERSION` upgrades from `1` to `2` with explicit non-destructive in-memory `v1 -> v2` migration and pre-mutation validation so Phase 14 saves load cleanly and corrupted saves never wipe live state.
