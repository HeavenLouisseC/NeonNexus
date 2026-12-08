# NEON NEXUS — Phase 15 Economy Model & Balancing Reference

## 1. Design Principles & Guardrails

All economic constants live centrally in [`scripts/economy/economy_config.gd`](../scripts/economy/economy_config.gd) and are evaluated deterministically by [`scripts/economy/economy_manager.gd`](../scripts/economy/economy_manager.gd):

- **Update Cadence**: `recalculate_snapshot()` executes strictly on state mutations (`GameState.state_mutated`) and whole simulated hours (`_process_hour_tick`), **never** per rendered frame. Frame rate has zero effect on financial outcomes.
- **Numeric Safety**: Every revenue, expense, profit, demand, efficiency, and valuation output is bounded and guarded against `NaN`, `INF`, negative revenue, and negative staffing counts.
- **Zero-Exploit Constraints**: Paused buildings contribute `0` supply/logistics/automation/finance bonuses and `0` RP; duplicate research IDs and duplicate objective/rival claims are rejected; all synergy bonuses are hard-capped.

---

## 2. City-Wide Macro Factors (`EconomyManager.compute_city_factors`)

### 2.1 City Demand Multiplier
$$\text{pop\_factor} = 0.86 + \operatorname{clamp}\!\left(\frac{\text{population}}{1800},\; 0.0,\; 0.65\right)$$
$$\text{city\_demand\_mult} = \operatorname{clamp}\!\left(\text{pop\_factor} + \text{research\_demand} + \text{event\_demand} + \text{stage6\_bonus},\; 0.55,\; 2.40\right)$$
- `stage6_bonus = +0.18` when `current_stage >= 6`.
- Hard ceiling `DEMAND_MAX = 2.40` prevents late-game demand inflation.

### 2.2 Supply Chain & Macro Synergies (Open Buildings Only)
- **Supply Output**: $\sum (\text{def.supply\_output} \times \text{level})$ across open buildings.
- **Supply Demand** (Retail & Food): $\sum (\text{def.production\_capacity} \times 0.14 \times \text{level})$.
- **Supply Coverage Ratio**: Early grace `0.94` for `<= 2` Retail/Food outlets; otherwise ramps `0.76 -> 0.95` below `55%` coverage (flagging `Supply Bottleneck` for `>= 3` outlets) and up to `1.28` (`SUPPLY_MAX_BONUS_RATIO`) with strong Industrial backing.
- **Supply Resource Discount**: Up to `-25%` (`SUPPLY_MAX_COST_DISCOUNT`) ingredient savings from owned Farms/Factories/Warehouses.
- **Hard Synergy Caps**: Logistics `<= +50%`, Automation Floor `[0.12, 0.72]`, Finance Synergy `<= +100%`, Maintenance Cost Reduction `<= -40%`, Resource Discount `<= -45%` (`-55%` combined with supply discount), Salary Discount `<= -30%`, Construction Discount `<= -30%`.

### 2.3 Deterministic Rival Competitive Pressure & Market Share
Each unacquired rival (`apex_retail`, `vanguard_ind`, `nova_tech`, `helios_cap`) operates in discrete presence tiers based on `valuation / base_valuation`:
- **Steady** (`< 1.5x`): `tier_mult = 1.00`
- **Expanding** (`1.5x–2.5x`): `tier_mult = 1.15`
- **Dominant** (`>= 2.5x`): `tier_mult = 1.30`

$$\text{rival\_implied\_rev} = \max\!\left(1000,\; \text{base\_valuation} \times \text{tier\_mult} \times 0.018\right)$$
$$\text{player\_share} = \frac{\text{player\_sector\_base\_rev}}{\text{player\_sector\_base\_rev} + \text{rival\_implied\_rev}}$$
$$\text{rival\_pressure} = \operatorname{clamp}\!\left(\text{base\_pressure} \times \text{tier\_mult} \times (1 - 0.65 \cdot \text{player\_share}),\; 0.02,\; \text{max\_pressure}\right)$$
- Acquiring a rival (`1.15x` valuation) permanently sets `rival_pressure = 0.0`, `player_share = 1.0`, and activates its permanent sector buyout bonus (`+15%` to `+22%`).
- Daily rival growth uses a deterministic logistic curve capped at `4.5x base_valuation` (`RIVAL_MAX_VALUATION_MULT`), preventing runaway late-game buyout walls.

---

## 3. Single-Building Deterministic Revenue, Capacity & Expenses

### 3.1 Paused Operations (`is_open == false`)
- `daily_revenue = 0.0`, `resource_cost = 0.0`, `rp_per_day = 0.0`.
- `maintenance = base_maintenance * level_maint_mult * cost_env_mult * 0.35` (standby upkeep).
- `property_tax` and assigned `salaries` remain payable until workers are unassigned or reassigned.

### 3.2 Employee Productivity & Role Specialization
- Skill productivity: `1.0 + (skill - 1) * 0.16` (Lv1 `1.00` .. Lv5 `1.64`).
- Role match bonus: `+12%` when role matches building sector (`EconomyConfig.ROLE_SECTOR_MATCH`), or `+8%` universal for `Shift Manager`.
- Per-worker productivity capped at `MAX_EMPLOYEE_PRODUCTIVITY = 2.00`.
- Coverage ratio capped at `MAX_STAFF_COVERAGE_RATIO = 1.25`:
  $$\text{staff\_eff} = \max\!\left(\text{auto\_floor},\; \min\!\left(1.25, \frac{\text{assigned}}{\text{required}}\right) \times \text{avg\_prod}\right)$$
  (Unstaffed businesses default to `auto_floor = 0.12`, creating meaningful loss pressure until staffed or automated.)

### 3.3 Pricing Strategy, Local Saturation, Demand & Capacity
- **Pricing Tiers**: Budget (`1.18x` demand, `0.88x` margin), Standard (`1.00x / 1.00x`), Premium (`0.86x` demand, `1.16x` margin).
- **Local District Saturation**: `0%` for up to `2` open businesses of the same `business_id` in the same district; `-6%` per additional duplicate, capped at `-18%`.
- **Local Demand Factor**:
  $$\text{local\_demand} = \operatorname{clamp}\!\left(\text{city\_demand\_mult} \times \text{price\_demand} \times (1 - \text{sat\_pen}) \times (1 - \text{rival\_press}),\; 0.55,\; 2.40\right)$$
- **Capacity Ceiling & Throughput**:
  $$\text{cap\_ceiling} = \text{staff\_eff} \times 1.15, \quad \text{demand\_served} = \min(\text{local\_demand},\; \text{cap\_ceiling})$$
  $$\text{service\_quality} = \operatorname{clamp}(0.85 + 0.15 \cdot \text{staff\_eff},\; 0.85,\; 1.25)$$
- **Daily Revenue**:
  $$\text{daily\_revenue} = \text{base\_rev} \times \text{lv\_mult} \times \text{demand\_served} \times \text{service\_quality} \times \text{price\_margin} \times \text{supply\_eff} \times \text{rev\_mult}$$
  where `lv_mult` scales `[1.0, 1.65, 2.45, 3.45, 4.75]` across Lv1–Lv5 and `rev_mult` sums district bonus (`+10%..+25%`), market events, global/category research, Lv3+ architecture bonus, and financial synergy.

### 3.4 Daily Expenses & Cash Settlement
- **Maintenance**: `base_maint * (1 + (lv - 1) * 0.60) * max(0.45, 1 - cost_red + event_cost_mod)`.
- **Stock / Resource Cost**: `base_res_cost * lv_mult * (1 - res_disc) * cost_env_mult * clamp(staff_eff, 0.35, 1.40)`.
- **Salaries**: Sum of assigned wages × `(1 - salary_discount)`, plus idle/unassigned employee wages included in empire P&L.
- **Property Upkeep**: `plot_price * 0.015` daily.
- **Loan Interest**: Settled once per completed day (`loan_balance * clamp(0.02 - 0.0025*banks - research, 0.005, 0.02)`).
- **Hourly Settlement**: `1/24` of projected daily revenue, expenses, and RP applies cleanly each whole simulation hour (`err = 0.00` over 24h verification).

---

## 4. One-Time Capital Flows & Bounds Verification

- **Land & District Licenses**: Neon Quarter (`$0`, Stage 1), Harbor Industrial (`$25K`, Stage 2), Midtown Plaza (`$110K`, Stage 3), Apex Tech Spire (`$450K`, Stage 4); plots priced per district base × proximity gradient.
- **Research Costs**: Cash + RP reserved on `start_research()`; cancelling refunds `75%` Cash and `100%` RP; timed progress advances `1.0x–1.75x` simulation hours per hour based on Research Lab RP output.
- **Objective Rewards**: Claimed once per stable objective ID (`claimed_objectives` guard).
- **30-Day (720-Hour) Verification**: Automated QA Test 30 confirmed bit-for-bit determinism across repeated seeded 30-day runs (`day31_cash = $231,840`, zero `NaN`/`INF`, bounded demand & rival caps).
