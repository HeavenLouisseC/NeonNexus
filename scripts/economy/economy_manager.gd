extends Node

## Real-time and daily economic simulation engine for NEON NEXUS.
## All HUD, Building Inspector, Economy Report, and test statistics derive directly from here.

var _last_whole_hour: int = 8
var _last_emitted_hour: float = -1.0
var _accum_day_revenue: float = 0.0
var _accum_day_expenses: float = 0.0
var _accum_day_rp: float = 0.0
var _crisis_alerted: bool = false


func _ready() -> void:
	GameState.game_reset.connect(_on_game_reset)
	GameState.game_loaded.connect(_on_game_loaded)
	GameState.state_mutated.connect(recalculate_snapshot)
	recalculate_snapshot()


func _on_game_reset() -> void:
	_last_whole_hour = int(floor(GameState.hour))
	_last_emitted_hour = -1.0
	_accum_day_revenue = 0.0
	_accum_day_expenses = 0.0
	_accum_day_rp = 0.0
	_crisis_alerted = false
	recalculate_snapshot()


func _on_game_loaded() -> void:
	_last_whole_hour = int(floor(GameState.hour))
	_last_emitted_hour = -1.0
	_accum_day_revenue = 0.0
	_accum_day_expenses = 0.0
	_accum_day_rp = 0.0
	_crisis_alerted = (GameState.cash < 0.0)
	recalculate_snapshot()


func _process(delta: float) -> void:
	if not GameState.session_active:
		return
	if PlatformManager != null and PlatformManager.is_app_paused():
		return
	var speed_mult: float = GameState.get_speed_multiplier()
	if speed_mult <= 0.0:
		return

	# Clamp frame delta so resuming from Android background/pause never creates duplicate ticks or unearned offline cash
	var safe_delta: float = minf(delta, 0.15)
	var hours_delta: float = (safe_delta / GameState.DAY_LENGTH_SECONDS) * 24.0 * speed_mult
	GameState.hour += hours_delta

	var current_whole_hour: int = int(floor(GameState.hour))
	while _last_whole_hour < current_whole_hour:
		_last_whole_hour += 1
		_process_hour_tick(_last_whole_hour)
		if _last_whole_hour >= 24:
			GameState.hour -= 24.0
			_last_whole_hour -= 24
			current_whole_hour -= 24
			_complete_day()

	# Throttle time_updated emissions to ~3-minute intervals instead of every 60fps frame
	if _last_emitted_hour < 0.0 or absf(GameState.hour - _last_emitted_hour) >= 0.05:
		_last_emitted_hour = GameState.hour
		GameState.time_updated.emit(GameState.day, GameState.hour)


func _process_hour_tick(completed_hour: int) -> void:
	var snap: Dictionary = recalculate_snapshot()
	var hourly_rev: float = float(snap["revenue"]) / 24.0
	var hourly_exp: float = float(snap["expenses"]) / 24.0
	var hourly_rp: float = float(snap["rp_per_day"]) / 24.0

	_accum_day_revenue += hourly_rev
	_accum_day_expenses += hourly_exp
	_accum_day_rp += hourly_rp

	if hourly_rev > 0.0:
		GameState.add_cash(hourly_rev, true)
	if hourly_exp > 0.0:
		GameState.force_deduct_cash(hourly_exp, true)
	if hourly_rp > 0.0:
		GameState.add_research_points(hourly_rp)

	# Cash-flow crisis safeguard notification when cash drops negative
	if GameState.cash < 0.0 and not _crisis_alerted:
		_crisis_alerted = true
		GameState.push_notification(
			"Cash Flow Deficit!",
			"Balance is negative (%s). Staff underperforming shops, reduce idle wages, or tap Nexus Credit Bank." % FormatUtils.money(GameState.cash),
			"warning"
		)
	elif GameState.cash >= 500.0:
		_crisis_alerted = false

	# Update per-building cumulative earnings & trigger floating 3D cash indicators every 6 hours
	var show_popups: bool = (completed_hour % 6 == 0)
	var per_b: Dictionary = snap["per_building"]
	for pid in per_b:
		var fin: Dictionary = per_b[pid]
		var hr_profit: float = float(fin["daily_profit"]) / 24.0
		if GameState.buildings.has(pid):
			GameState.buildings[pid]["total_earned"] = float(GameState.buildings[pid].get("total_earned", 0.0)) + hr_profit
		if show_popups and absf(hr_profit * 6.0) >= 25.0:
			GameState.floating_cash_requested.emit(pid, hr_profit * 6.0)

	# Tick active simulation-clock research project (zero real-time timers!)
	ProgressionManager.tick_research_hour(float(snap["rp_per_day"]))

	# Periodic objective/stage check
	if completed_hour % 4 == 0:
		ProgressionManager.evaluate_all()


func _complete_day() -> void:
	# Settle daily loan interest if any
	var loan_interest: float = 0.0
	if GameState.loan_balance > 0.0:
		loan_interest = round(GameState.loan_balance * GameState.get_daily_loan_interest_rate())
		GameState.force_deduct_cash(loan_interest, true)
		_accum_day_expenses += loan_interest

	var net_day: float = _accum_day_revenue - _accum_day_expenses
	if net_day > GameState.peak_daily_profit:
		GameState.peak_daily_profit = net_day

	var snap: Dictionary = recalculate_snapshot()
	var summary: Dictionary = {
		"day": GameState.day,
		"revenue": round(_accum_day_revenue),
		"expenses": round(_accum_day_expenses),
		"profit": round(net_day),
		"cash": round(GameState.cash),
		"valuation": round(GameState.get_total_valuation()),
		"loan_interest": loan_interest,
	}
	GameState.daily_history.append(summary)
	if GameState.daily_history.size() > 30:
		GameState.daily_history.pop_front()

	# Check meaningful per-building economic notifications
	_check_economic_alerts(snap)

	# Advance day
	GameState.day += 1
	_accum_day_revenue = 0.0
	_accum_day_expenses = 0.0
	_accum_day_rp = 0.0

	GameState.day_completed.emit(GameState.day, summary)
	ProgressionManager.on_new_day(GameState.day, summary)

	# Clear periodic autosave every 5 in-game days
	if AudioManager.autosave_enabled and GameState.day % 5 == 0:
		var sm := get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("save_autosave"):
			sm.call("save_autosave")


func _check_economic_alerts(snap: Dictionary) -> void:
	var per_b: Dictionary = snap["per_building"]
	var alerted_bottleneck: bool = false
	for pid in per_b:
		if not GameState.buildings.has(pid):
			continue
		var b: Dictionary = GameState.buildings[pid]
		var fin: Dictionary = per_b[pid]
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def == null:
			continue
		var prof: float = float(fin["daily_profit"])
		if prof > 100.0 and not bool(b.get("was_profitable", false)):
			b["was_profitable"] = true
			b["alerted_loss"] = false
			GameState.push_notification(
				"Profitable Business!",
				"%s is now generating %s/day profit." % [def.display_name, FormatUtils.money_signed(prof)],
				"success"
			)
		elif prof < -50.0 and not bool(b.get("alerted_loss", false)):
			b["alerted_loss"] = true
			GameState.push_notification(
				"Operating at a Loss",
				"%s is losing %s/day (%s)." % [def.display_name, FormatUtils.money(absf(prof)), str(fin["status"])],
				"warning"
			)
		elif not alerted_bottleneck and str(fin["status"]) == "Supply Bottleneck":
			alerted_bottleneck = true
			GameState.push_notification(
				"Supply Chain Bottleneck",
				"Build Farms, Factories, or Warehouses to boost Retail & Food efficiency!",
				"warning"
			)


# --- City-Wide Macro Modifiers & Rival Sector Competition ---
func compute_city_factors() -> Dictionary:
	var pop: int = GameState.get_city_population()
	var supply_output: float = 0.0
	var supply_demand: float = 0.0
	var logistics_bonus: float = ProgressionManager.get_logistics_research_bonus()
	var automation_floor: float = EconomyConfig.BASE_AUTOMATION_FLOOR + ProgressionManager.get_automation_floor_research()
	var finance_synergy: float = 0.0
	var retail_food_count: int = 0
	var same_type_in_district: Dictionary = {} # "district_id|business_id" -> open count
	var sector_base_rev: Dictionary = {} # category -> estimated player base daily revenue

	for pid in GameState.buildings:
		var b: Dictionary = GameState.buildings[pid]
		if not bool(b.get("is_open", true)):
			continue
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def == null:
			continue
		var lv: int = int(b["level"])
		var pinfo: Dictionary = GameState.plots.get(pid, {})
		var did: String = str(pinfo.get("district_id", ""))
		var dkey: String = "%s|%s" % [did, def.id]
		same_type_in_district[dkey] = int(same_type_in_district.get(dkey, 0)) + 1
		sector_base_rev[def.category] = float(sector_base_rev.get(def.category, 0.0)) + def.base_revenue * def.get_level_revenue_mult(lv)

		if def.supply_output > 0.0:
			supply_output += def.supply_output * float(lv)
		if def.category == "Retail" or def.category == "Food":
			supply_demand += def.production_capacity * EconomyConfig.SUPPLY_DEMAND_FACTOR * float(lv)
			retail_food_count += 1
		if def.logistics_bonus > 0.0:
			logistics_bonus += def.logistics_bonus * float(lv)
		if def.automation_bonus > 0.0:
			automation_floor += def.automation_bonus * float(lv)
		if def.finance_bonus > 0.0:
			finance_synergy += def.finance_bonus * (1.0 + float(lv - 1) * 0.25)

	logistics_bonus = clampf(logistics_bonus, 0.0, EconomyConfig.MAX_LOGISTICS_BONUS)
	automation_floor = clampf(automation_floor, EconomyConfig.BASE_AUTOMATION_FLOOR, EconomyConfig.MAX_AUTOMATION_FLOOR)
	finance_synergy = clampf(finance_synergy, 0.0, EconomyConfig.MAX_FINANCE_SYNERGY)

	# Customer demand scales organically with city population, Stage 6 prestige, marketing research, and market events
	var pop_factor: float = EconomyConfig.DEMAND_BASE + clampf(float(pop) / EconomyConfig.DEMAND_POP_DIVISOR, 0.0, EconomyConfig.DEMAND_POP_CAP)
	var event_demand: float = float(GameState.active_event.get("demand_mod", 0.0))
	var stage6_bonus: float = EconomyConfig.STAGE6_DEMAND_BONUS if GameState.current_stage >= 6 else 0.0
	var demand_mult: float = clampf(pop_factor + ProgressionManager.get_demand_research_bonus() + event_demand + stage6_bonus, EconomyConfig.DEMAND_MIN, EconomyConfig.DEMAND_MAX)

	# Bounded deterministic Rival Sector Pressure & Market Share
	var rival_pressure_by_sector: Dictionary = {}
	var rival_name_by_sector: Dictionary = {}
	var player_share_by_sector: Dictionary = {}
	for rv in GameState.rivals:
		var sec: String = str(rv.get("sector", ""))
		if sec.is_empty():
			continue
		var p_rev: float = float(sector_base_rev.get(sec, 0.0))
		if bool(rv.get("acquired", false)):
			rv["player_share"] = 1.0
			rv["active_pressure"] = 0.0
			rival_pressure_by_sector[sec] = 0.0
			player_share_by_sector[sec] = 1.0
			continue
		var val: float = float(rv.get("valuation", 100000.0))
		var base_val: float = maxf(1.0, float(rv.get("base_valuation", val)))
		var val_ratio: float = val / base_val
		# Discrete competitive presence tiers prevent noisy daily micro-drift while escalating pressure meaningfully over weeks!
		var tier_mult: float = 1.0 if val_ratio < 1.5 else (1.15 if val_ratio < 2.5 else 1.30)
		var tier_label: String = "Steady" if val_ratio < 1.5 else ("Expanding" if val_ratio < 2.5 else "Dominant")
		var rival_implied_rev: float = maxf(1000.0, base_val * tier_mult * EconomyConfig.RIVAL_IMPLIED_REV_FACTOR)
		var share: float = clampf(p_rev / maxf(1.0, p_rev + rival_implied_rev), 0.0, 1.0)
		var base_p: float = float(rv.get("base_pressure", 0.06))
		var max_p: float = float(rv.get("max_pressure", 0.10))
		var pressure: float = clampf(base_p * tier_mult * (1.0 - share * 0.65), EconomyConfig.RIVAL_MIN_PRESSURE, max_p)
		rv["player_share"] = share
		rv["active_pressure"] = pressure
		rv["presence_tier"] = tier_label
		rival_pressure_by_sector[sec] = pressure
		rival_name_by_sector[sec] = str(rv.get("name", "Rival"))
		player_share_by_sector[sec] = share

	# Supply chain health for Retail & Food
	var supply_ratio: float = 1.0
	var supply_bottleneck: bool = false
	if supply_demand > 0.0:
		if retail_food_count <= 2 and supply_output <= 0.0:
			supply_ratio = EconomyConfig.SUPPLY_GRACE_RATIO # Gentle early-game startup grace
		else:
			var coverage: float = supply_output / maxf(1.0, supply_demand)
			if coverage < EconomyConfig.SUPPLY_BOTTLENECK_THRESHOLD:
				supply_ratio = lerpf(0.76, 0.95, coverage / EconomyConfig.SUPPLY_BOTTLENECK_THRESHOLD)
				supply_bottleneck = (retail_food_count >= 3)
			else:
				supply_ratio = clampf(0.95 + (coverage - EconomyConfig.SUPPLY_BOTTLENECK_THRESHOLD) * 0.28, 0.95, EconomyConfig.SUPPLY_MAX_BONUS_RATIO)

	var supply_cost_discount: float = clampf(supply_output / maxf(80.0, supply_demand * 2.5), 0.0, EconomyConfig.SUPPLY_MAX_COST_DISCOUNT)

	return {
		"population": pop,
		"demand_mult": demand_mult,
		"supply_output": supply_output,
		"supply_demand": supply_demand,
		"supply_ratio": supply_ratio,
		"supply_bottleneck": supply_bottleneck,
		"supply_cost_discount": supply_cost_discount,
		"logistics_bonus": logistics_bonus,
		"automation_floor": automation_floor,
		"finance_synergy": finance_synergy,
		"same_type_in_district": same_type_in_district,
		"rival_pressure_by_sector": rival_pressure_by_sector,
		"rival_name_by_sector": rival_name_by_sector,
		"player_share_by_sector": player_share_by_sector,
	}


# --- Single Building Deterministic Financial Calculation ---
func calculate_building_financials(plot_id: String, city_factors: Dictionary = {}) -> Dictionary:
	if not GameState.buildings.has(plot_id):
		return {}
	if city_factors.is_empty():
		city_factors = compute_city_factors()

	var b: Dictionary = GameState.buildings[plot_id]
	var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
	if def == null:
		return {}

	var lv: int = int(b["level"])
	var is_open: bool = bool(b.get("is_open", true))
	var pricing_tier: int = clampi(int(b.get("pricing_tier", 1)), 0, 2)
	var pricing_name: String = EconomyConfig.PRICING_NAMES[pricing_tier]
	var price_demand_mult: float = EconomyConfig.PRICING_DEMAND_MULTS[pricing_tier]
	var price_margin_mult: float = EconomyConfig.PRICING_MARGIN_MULTS[pricing_tier]

	var req_emp: int = def.get_required_employees(lv)
	var assigned: Array[Dictionary] = GameState.get_employees_for_plot(plot_id)
	var assigned_count: int = assigned.size()

	# 1. Staffing, Role Specialization & Productivity Efficiency
	var total_salaries: float = 0.0
	var prod_sum: float = 0.0
	var role_match_count: int = 0
	var role_bonus_sum: float = 0.0
	var salary_discount: float = ProgressionManager.get_salary_discount()
	for emp in assigned:
		total_salaries += float(emp["salary"]) * (1.0 - salary_discount)
		var rbonus: float = GameState.get_role_match_bonus(emp, def.category)
		if rbonus > 0.001:
			role_match_count += 1
			role_bonus_sum += rbonus
		var eff_emp_prod: float = clampf(float(emp.get("productivity", 1.0)) + rbonus, 0.5, EconomyConfig.MAX_EMPLOYEE_PRODUCTIVITY)
		prod_sum += eff_emp_prod

	var avg_role_bonus: float = (role_bonus_sum / float(assigned_count)) if assigned_count > 0 else 0.0
	var auto_floor: float = float(city_factors["automation_floor"])
	var staff_eff: float = 1.0
	if req_emp > 0:
		if assigned_count == 0:
			staff_eff = auto_floor
		else:
			var avg_prod: float = clampf((prod_sum / float(assigned_count)) + ProgressionManager.get_staff_productivity_bonus(), 0.5, EconomyConfig.MAX_EMPLOYEE_PRODUCTIVITY)
			var coverage: float = minf(EconomyConfig.MAX_STAFF_COVERAGE_RATIO, float(assigned_count) / float(req_emp))
			staff_eff = maxf(auto_floor, coverage * avg_prod)

	# 2. Expenses Environment & Paused Early Return
	var plot_data: Dictionary = GameState.plots.get(plot_id, {})
	var did: String = str(plot_data.get("district_id", ""))
	var cost_red: float = ProgressionManager.get_cost_reduction()
	var res_disc: float = clampf(ProgressionManager.get_resource_discount() + float(city_factors["supply_cost_discount"]), 0.0, 0.55)
	var event_cost_mod: float = float(GameState.active_event.get("cost_mod", 0.0))
	var cost_env_mult: float = maxf(0.45, 1.0 - cost_red + event_cost_mod)
	var prop_tax: float = float(plot_data.get("price", 0.0)) * EconomyConfig.PROPERTY_TAX_RATE

	if not is_open:
		var standby_maint: float = def.base_maintenance * def.get_level_maint_mult(lv) * cost_env_mult * EconomyConfig.PAUSED_MAINTENANCE_MULT
		var paused_exp: float = standby_maint + total_salaries + prop_tax
		var paused_issues: Array[String] = ["Operations paused by owner (35% standby upkeep, zero revenue or stock cost)."]
		if assigned_count > 0:
			paused_issues.append("Paying %s/day to %d idle assigned workers — unassign or reassign them." % [FormatUtils.money(total_salaries), assigned_count])
		return {
			"plot_id": plot_id,
			"business_id": def.id,
			"display_name": def.display_name,
			"category": def.category,
			"level": lv,
			"is_open": false,
			"pricing_tier": pricing_tier,
			"pricing_name": pricing_name,
			"daily_revenue": 0.0,
			"daily_expenses": paused_exp,
			"daily_profit": -paused_exp,
			"maintenance": standby_maint,
			"resource_cost": 0.0,
			"salaries": total_salaries,
			"property_tax": prop_tax,
			"staff_assigned": assigned_count,
			"staff_required": req_emp,
			"staff_efficiency": 0.0,
			"role_match_count": role_match_count,
			"role_match_bonus": avg_role_bonus,
			"demand_factor": 0.0,
			"saturation_penalty": 0.0,
			"rival_pressure": 0.0,
			"capacity_units": 0.0,
			"demand_units": 0.0,
			"capacity_utilization": 0.0,
			"demand_satisfaction": 0.0,
			"supply_efficiency": 1.0,
			"overall_efficiency": 0.0,
			"rp_per_day": 0.0,
			"district_bonus": 0.0,
			"health_score": 45,
			"health_grade": "Paused",
			"issues": paused_issues,
			"diagnosis": paused_issues[0],
			"status": "Paused",
		}

	# 3. Supply & Logistics Efficiency
	var supply_eff: float = 1.0 + float(city_factors["logistics_bonus"]) * 0.5
	var is_bottleneck: bool = false
	if def.category == "Retail" or def.category == "Food":
		supply_eff = float(city_factors["supply_ratio"]) + float(city_factors["logistics_bonus"]) * 0.65
		is_bottleneck = bool(city_factors["supply_bottleneck"])

	# 4. District Specialization Bonus
	var dist_bonus: float = 0.0
	if did == "neon_quarter" and (def.category == "Retail" or def.category == "Civic"):
		dist_bonus = 0.10
	elif did == "harbor_industrial" and def.category == "Industrial":
		dist_bonus = 0.20
	elif did == "midtown_commerce" and (def.category == "Food" or def.category == "Entertainment"):
		dist_bonus = 0.20
	elif did == "apex_spire" and (def.category == "Technology" or def.category == "Financial"):
		dist_bonus = 0.25

	# 5. Local Saturation, Rival Competitive Pressure & Bounded Demand/Capacity Model
	var same_map: Dictionary = city_factors.get("same_type_in_district", {})
	var same_cnt: int = int(same_map.get("%s|%s" % [did, def.id], 1))
	var sat_excess: int = maxi(0, same_cnt - EconomyConfig.SATURATION_FREE_COUNT)
	var saturation_penalty: float = minf(EconomyConfig.SATURATION_MAX_PENALTY, float(sat_excess) * EconomyConfig.SATURATION_STEP)

	var rival_p_map: Dictionary = city_factors.get("rival_pressure_by_sector", {})
	var rival_n_map: Dictionary = city_factors.get("rival_name_by_sector", {})
	var rival_pressure: float = float(rival_p_map.get(def.category, 0.0))
	var rival_name: String = str(rival_n_map.get(def.category, ""))

	var base_city_demand: float = float(city_factors["demand_mult"])
	var local_demand_factor: float = clampf(
		base_city_demand * price_demand_mult * (1.0 - saturation_penalty) * (1.0 - rival_pressure),
		EconomyConfig.DEMAND_MIN,
		EconomyConfig.DEMAND_MAX
	)

	var lv_mult: float = def.get_level_revenue_mult(lv)
	var cap_ceiling: float = (staff_eff * EconomyConfig.CAPACITY_FLEX_MULT) if req_emp > 0 else EconomyConfig.DEMAND_MAX
	var capacity_units: float = maxf(1.0, def.production_capacity * lv_mult * cap_ceiling)
	var demand_units: float = maxf(0.0, def.production_capacity * lv_mult * local_demand_factor)
	var served_units: float = minf(capacity_units, demand_units)
	var capacity_utilization: float = clampf(served_units / capacity_units, 0.0, 1.0)
	var demand_satisfaction: float = clampf(served_units / maxf(1.0, demand_units), 0.0, 1.0)

	var demand_served_factor: float = minf(local_demand_factor, cap_ceiling)
	var service_quality_mult: float = clampf(0.85 + 0.15 * staff_eff, 0.85, 1.25)

	# 6. Research, Event & Finance Multipliers
	var event_cat_bonuses: Dictionary = GameState.active_event.get("category_bonus", {})
	var event_cat_mod: float = float(event_cat_bonuses.get(def.category, 0.0))
	var research_global: float = ProgressionManager.get_revenue_bonus_global()
	var research_cat: float = ProgressionManager.get_category_research_bonus(def.category)
	var high_lv_bonus: float = ProgressionManager.get_high_level_bonus() if lv >= 3 else 0.0
	var fin_synergy: float = float(city_factors["finance_synergy"])

	var rev_mult: float = (1.0 + dist_bonus + event_cat_mod + research_global + research_cat + high_lv_bonus + fin_synergy)
	var daily_revenue: float = maxf(0.0, def.base_revenue * lv_mult * demand_served_factor * service_quality_mult * price_margin_mult * supply_eff * rev_mult)

	# 7. Expenses Calculation (Maintenance + Resources + Salaries + Property Upkeep)
	var maint: float = def.base_maintenance * def.get_level_maint_mult(lv) * cost_env_mult
	var res_cost: float = def.base_resource_cost * lv_mult * (1.0 - res_disc) * cost_env_mult * clampf(staff_eff, 0.35, 1.4)
	var daily_expenses: float = maxf(0.0, maint + res_cost + total_salaries + prop_tax)
	var daily_profit: float = daily_revenue - daily_expenses
	if is_nan(daily_revenue) or is_inf(daily_revenue):
		daily_revenue = 0.0
	if is_nan(daily_expenses) or is_inf(daily_expenses):
		daily_expenses = 0.0
	daily_profit = daily_revenue - daily_expenses

	# 8. Research Point Output
	var rp_day: float = 0.0
	if def.research_points_per_day > 0.0:
		rp_day = def.research_points_per_day * float(lv) * clampf(staff_eff, 0.3, 1.5) * ProgressionManager.get_rp_multiplier()

	# 9. Business Health Score (0-100) & Plain-Language Root-Cause Diagnostics
	var overall_eff: float = clampf((staff_eff * 0.65 + clampf(supply_eff, 0.5, 1.4) * 0.35), 0.0, 1.6)
	var issues: Array[String] = []
	var health: float = 100.0

	if req_emp > 0 and assigned_count < req_emp:
		var deficit: int = req_emp - assigned_count
		issues.append("Insufficient staffing (%d/%d assigned — hire or assign %d more)." % [assigned_count, req_emp, deficit])
		health -= 34.0 * (float(deficit) / float(req_emp))
	if is_bottleneck:
		issues.append("Supply bottleneck (%d%% supply coverage — build Farms, Factories, or Warehouses)." % int(round(float(city_factors["supply_ratio"]) * 100.0)))
		health -= 22.0
	if saturation_penalty > 0.01:
		issues.append("Local saturation (-%d%% demand from %d identical businesses in this district)." % [int(round(saturation_penalty * 100.0)), same_cnt])
		health -= saturation_penalty * 70.0
	if rival_pressure > 0.025 and not rival_name.is_empty():
		issues.append("Rival competition (-%d%% %s demand from %s — outscale or acquire them)." % [int(round(rival_pressure * 100.0)), def.category, rival_name])
		health -= rival_pressure * 60.0
	if demand_satisfaction < 0.92 and req_emp > 0:
		issues.append("Capacity capped (%d%% demand unmet — upgrade building, train staff, or switch to Premium pricing)." % int(round((1.0 - demand_satisfaction) * 100.0)))
		health -= (1.0 - demand_satisfaction) * 28.0
	elif capacity_utilization < 0.72 and assigned_count >= req_emp:
		issues.append("Excess capacity (%d%% utilized — try Budget pricing or Marketing research)." % int(round(capacity_utilization * 100.0)))
		health -= (0.75 - capacity_utilization) * 24.0
	if daily_profit < 0.0:
		issues.append("Operating expenses (%s/d) exceed revenue (%s/d) — staff up, cut costs, or pause operations." % [FormatUtils.money(daily_expenses), FormatUtils.money(daily_revenue)])
		health -= 30.0

	var health_score: int = clampi(int(round(health)), 5, 100)
	var health_grade: String = "Excellent" if health_score >= 88 else ("Healthy" if health_score >= 70 else ("Strained" if health_score >= 45 else "Critical"))
	var diagnosis: String = issues[0] if not issues.is_empty() else "Strong performance — balanced staffing, supply, and customer demand."

	# 10. Operational Status Label
	var status_label: String = "Optimal"
	if daily_profit < 0.0:
		status_label = "Operating at Loss"
	elif req_emp > 0 and assigned_count < req_emp:
		status_label = "Understaffed (%d/%d)" % [assigned_count, req_emp]
	elif is_bottleneck:
		status_label = "Supply Bottleneck"
	elif overall_eff >= 1.15 and health_score >= 82:
		status_label = "Booming"
	else:
		status_label = "Profitable"

	return {
		"plot_id": plot_id,
		"business_id": def.id,
		"display_name": def.display_name,
		"category": def.category,
		"level": lv,
		"is_open": true,
		"pricing_tier": pricing_tier,
		"pricing_name": pricing_name,
		"daily_revenue": daily_revenue,
		"daily_expenses": daily_expenses,
		"daily_profit": daily_profit,
		"maintenance": maint,
		"resource_cost": res_cost,
		"salaries": total_salaries,
		"property_tax": prop_tax,
		"staff_assigned": assigned_count,
		"staff_required": req_emp,
		"staff_efficiency": staff_eff,
		"role_match_count": role_match_count,
		"role_match_bonus": avg_role_bonus,
		"demand_factor": local_demand_factor,
		"saturation_penalty": saturation_penalty,
		"rival_pressure": rival_pressure,
		"capacity_units": capacity_units,
		"demand_units": demand_units,
		"capacity_utilization": capacity_utilization,
		"demand_satisfaction": demand_satisfaction,
		"supply_efficiency": supply_eff,
		"overall_efficiency": overall_eff,
		"rp_per_day": rp_day,
		"district_bonus": dist_bonus,
		"health_score": health_score,
		"health_grade": health_grade,
		"issues": issues,
		"diagnosis": diagnosis,
		"status": status_label,
	}


func recalculate_snapshot() -> Dictionary:
	var city_factors: Dictionary = compute_city_factors()
	var total_rev: float = 0.0
	var total_exp: float = 0.0
	var total_maint: float = 0.0
	var total_res: float = 0.0
	var total_sal: float = 0.0
	var total_tax: float = 0.0
	var total_rp: float = 2.5 # Baseline entrepreneur R&D insight so players aren't softlocked before building a Lab
	var per_building: Dictionary = {}
	var rev_by_category: Dictionary = {}

	for cat in BusinessCatalog.CATEGORIES:
		rev_by_category[cat] = 0.0

	for pid in GameState.buildings:
		var fin: Dictionary = calculate_building_financials(pid, city_factors)
		if fin.is_empty():
			continue
		per_building[pid] = fin
		total_rev += float(fin["daily_revenue"])
		total_exp += float(fin["daily_expenses"])
		total_maint += float(fin["maintenance"])
		total_res += float(fin["resource_cost"])
		total_sal += float(fin["salaries"])
		total_tax += float(fin["property_tax"])
		total_rp += float(fin["rp_per_day"])
		var cat: String = str(fin["category"])
		rev_by_category[cat] = float(rev_by_category.get(cat, 0.0)) + float(fin["daily_revenue"])

		# Cache live values on building state for easy inspection
		GameState.buildings[pid]["last_daily_revenue"] = float(fin["daily_revenue"])
		GameState.buildings[pid]["last_daily_expenses"] = float(fin["daily_expenses"])
		GameState.buildings[pid]["last_daily_profit"] = float(fin["daily_profit"])
		GameState.buildings[pid]["last_efficiency"] = float(fin["overall_efficiency"])
		GameState.buildings[pid]["status"] = str(fin["status"])

	# Include idle/unassigned employee salaries in total expenses!
	var salary_discount: float = ProgressionManager.get_salary_discount()
	var idle_sal: float = 0.0
	for emp in GameState.employees:
		if str(emp["assigned_plot_id"]).is_empty():
			idle_sal += float(emp["salary"]) * (1.0 - salary_discount)
	total_sal += idle_sal
	total_exp += idle_sal

	# Projected daily loan interest
	var loan_interest: float = GameState.loan_balance * GameState.get_daily_loan_interest_rate()
	total_exp += loan_interest

	var snapshot: Dictionary = {
		"revenue": total_rev,
		"expenses": total_exp,
		"net_profit": total_rev - total_exp,
		"maintenance": total_maint,
		"resource_cost": total_res,
		"salaries": total_sal,
		"idle_salaries": idle_sal,
		"property_tax": total_tax,
		"loan_interest": loan_interest,
		"rp_per_day": total_rp,
		"per_building": per_building,
		"rev_by_category": rev_by_category,
		"city_factors": city_factors,
	}
	GameState.last_economy_snapshot = snapshot
	GameState.economy_updated.emit(snapshot)
	return snapshot


## Helper for deterministic QA verification: runs N simulated hours cleanly without waiting real time.
func debug_simulate_hours(hours_count: int) -> Dictionary:
	for _i in range(hours_count):
		_last_whole_hour += 1
		_process_hour_tick(_last_whole_hour)
		if _last_whole_hour >= 24:
			_last_whole_hour -= 24
			_complete_day()
	GameState.hour = float(_last_whole_hour)
	GameState.time_updated.emit(GameState.day, GameState.hour)
	return recalculate_snapshot()
