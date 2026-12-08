extends Node

## Central mutable game state and event bus for NEON NEXUS: BILLIONAIRE CITY.
## All simulation, UI, city visuals, and persistence synchronize through this singleton.

signal cash_changed(new_cash: float, delta: float)
signal time_updated(day: int, hour: float)
signal speed_changed(sim_speed: int)
@warning_ignore("unused_signal")
signal day_completed(day: int, summary: Dictionary)
signal plot_purchased(plot_id: String)
signal district_unlocked(district_id: String)
signal building_constructed(plot_id: String, building_data: Dictionary)
signal building_upgraded(plot_id: String, new_level: int)
signal building_demolished(plot_id: String)
signal building_operations_changed(plot_id: String)
signal selection_changed(plot_id: String)
signal placement_mode_changed(business_id: String)
signal employees_changed()
signal candidates_changed()
@warning_ignore("unused_signal")
signal research_unlocked(research_id: String)
@warning_ignore("unused_signal")
signal research_progress_changed(active_research: Dictionary)
signal research_points_changed(rp: float)
signal objective_updated()
@warning_ignore("unused_signal")
signal achievement_unlocked(ach_data: Dictionary)
@warning_ignore("unused_signal")
signal stage_changed(new_stage: int, stage_info: Dictionary)
@warning_ignore("unused_signal")
signal progression_history_changed()
signal market_event_changed(event_data: Dictionary)
@warning_ignore("unused_signal")
signal economy_updated(snapshot: Dictionary)
signal rivals_updated()
signal contracts_updated()
signal notification_pushed(title: String, body: String, kind: String)
@warning_ignore("unused_signal")
signal floating_cash_requested(plot_id: String, amount: float)
signal state_mutated()
signal game_loaded()
signal game_reset()

const STARTING_CASH: float = 18000.0
const BASE_POPULATION: int = 450
const BASE_WORKFORCE_CAP: int = 12
const DAY_LENGTH_SECONDS: float = 24.0 # 1 in-game hour = 1 real second at 1x speed

const COL_OFFSETS: Array[float] = [8.5, 17.5, 29.0, 38.0]
const ROW_OFFSETS: Array[float] = [8.5, 17.5, 29.0]

const FIRST_NAMES: Array[String] = [
	"Maya", "Liam", "Sora", "Elena", "Marcus", "Aria", "Kenji", "Nadia",
	"Devon", "Chloe", "Zane", "Priya", "Lucas", "Yuki", "Tariq", "Nova",
	"Julian", "Mei", "Victor", "Kira", "Owen", "Hana", "Mateo", "Celine",
]
const LAST_NAMES: Array[String] = [
	"Chen", "Vance", "Sato", "Reyes", "Kowalski", "Park", "Alvarez", "Mercer",
	"Lin", "Moreau", "Patel", "Okafor", "Volkov", "Kim", "Sterling", "Cruz",
	"Nakamura", "Hayes", "Singh", "Thorne", "Vega", "Mori", "Brooks", "Solis",
]
const ROLES: Array[String] = [
	"Retail Associate", "Hospitality Lead", "Supply Analyst", "Operations Tech",
	"Systems Engineer", "Finance Associate", "Shift Manager", "Automation Specialist",
]

# --- Financial State ---
var cash: float = STARTING_CASH
var lifetime_revenue: float = 0.0
var lifetime_expenses: float = 0.0
var peak_daily_profit: float = 0.0
var total_buildings_constructed: int = 0
var total_upgrades_performed: int = 0
var total_employees_trained: int = 0
var loan_balance: float = 0.0

# --- Time State ---
var day: int = 1
var hour: float = 8.0
var sim_speed: int = 1 # 0=Paused, 1=1x, 2=2x, 3=4x
var _last_nonzero_speed: int = 1

# --- Empire State ---
var current_stage: int = 1
var research_points: float = 25.0
var unlocked_districts: Array[String] = ["neon_quarter"]
var plots: Dictionary = {} # plot_id -> {id, district_id, col, row, position, owned, price}
var buildings: Dictionary = {} # plot_id -> {plot_id, business_id, level, constructed_day, total_earned, last_daily_profit, status, was_profitable}

# --- Employees ---
var employees: Array[Dictionary] = []
var candidates: Array[Dictionary] = []
var _next_emp_id: int = 1

# --- Progression & Events ---
var unlocked_research: Array[String] = []
var active_research: Dictionary = {} # {id, hours_required, hours_done, started_day, paid_cash, paid_rp}
var completed_objectives: Array[String] = []
var claimed_objectives: Array[String] = []
var unlocked_achievements: Array[String] = []
var progression_history: Array[Dictionary] = [] # [{day, kind, title, detail}]
var daily_history: Array[Dictionary] = [] # [{day, revenue, expenses, profit, cash, valuation}]
var active_event: Dictionary = {}
var active_contracts: Array[Dictionary] = []
var rivals: Array[Dictionary] = []
var rival_feed: Array[String] = []

# --- Runtime UI Interaction State (not persisted) ---
var selected_plot_id: String = ""
var placement_business_id: String = ""
var onboarding_dismissed: bool = false
var last_economy_snapshot: Dictionary = {}
var session_active: bool = false


func _ready() -> void:
	new_game(false)


func new_game(emit_signals: bool = true) -> void:
	cash = STARTING_CASH
	lifetime_revenue = 0.0
	lifetime_expenses = 0.0
	peak_daily_profit = 0.0
	total_buildings_constructed = 0
	total_upgrades_performed = 0
	total_employees_trained = 0
	loan_balance = 0.0

	day = 1
	hour = 8.0
	sim_speed = 1
	_last_nonzero_speed = 1

	current_stage = 1
	research_points = 25.0
	unlocked_districts = ["neon_quarter"]
	plots.clear()
	buildings.clear()
	employees.clear()
	candidates.clear()
	_next_emp_id = 1

	unlocked_research.clear()
	active_research = {}
	completed_objectives.clear()
	claimed_objectives.clear()
	unlocked_achievements.clear()
	progression_history.clear()
	daily_history.clear()
	active_event = {}
	active_contracts.clear()
	rival_feed.clear()
	selected_plot_id = ""
	placement_business_id = ""
	onboarding_dismissed = false

	_build_initial_plots()
	_init_rivals()
	refresh_candidates(false)

	if emit_signals:
		game_reset.emit()
		cash_changed.emit(cash, 0.0)
		time_updated.emit(day, hour)
		speed_changed.emit(sim_speed)
		employees_changed.emit()
		candidates_changed.emit()
		rivals_updated.emit()


func _build_initial_plots() -> void:
	var quadrants: Array[Dictionary] = [
		{"id": "neon_quarter", "sx": -1.0, "sz": 1.0},
		{"id": "harbor_industrial", "sx": -1.0, "sz": -1.0},
		{"id": "midtown_commerce", "sx": 1.0, "sz": 1.0},
		{"id": "apex_spire", "sx": 1.0, "sz": -1.0},
	]
	for q in quadrants:
		var did: String = q["id"]
		var sx: float = float(q["sx"])
		var sz: float = float(q["sz"])
		var dinfo: Dictionary = BusinessCatalog.get_district(did)
		var base_price: float = float(dinfo.get("plot_base_cost", 3000.0))
		for row in range(ROW_OFFSETS.size()):
			for col in range(COL_OFFSETS.size()):
				var pid: String = "%s_%d_%d" % [did, col, row]
				var pos := Vector3(sx * COL_OFFSETS[col], 0.0, sz * ROW_OFFSETS[row])
				# Slight price gradient based on proximity to central boulevard
				var dist_tier: int = col + row
				var price: float = round((base_price * (1.0 + float(dist_tier) * 0.14)) / 100.0) * 100.0
				var is_starter: bool = (pid == "neon_quarter_0_0")
				plots[pid] = {
					"id": pid,
					"district_id": did,
					"col": col,
					"row": row,
					"position": pos,
					"owned": is_starter,
					"price": 0.0 if is_starter else price,
				}


func _init_rivals() -> void:
	rivals = [
		{
			"id": "apex_retail",
			"name": "Apex Retail Group",
			"sector": "Retail",
			"strategy": "Low-Cost Volume",
			"strategy_desc": "Floods downtown streets with discount storefronts, pressuring Retail demand until outscaled or acquired.",
			"base_valuation": 85000.0,
			"valuation": 85000.0,
			"growth_rate": 0.024,
			"base_pressure": 0.06,
			"max_pressure": 0.09,
			"player_share": 0.0,
			"active_pressure": 0.06,
			"acquired": false,
			"buyout_bonus": 0.15,
		},
		{
			"id": "vanguard_ind",
			"name": "Vanguard Logistics",
			"sector": "Industrial",
			"strategy": "Supply Consolidator",
			"strategy_desc": "Controls port freight corridors, creating Industrial demand pressure and competing for harbor capacity.",
			"base_valuation": 420000.0,
			"valuation": 420000.0,
			"growth_rate": 0.027,
			"base_pressure": 0.06,
			"max_pressure": 0.08,
			"player_share": 0.0,
			"active_pressure": 0.06,
			"acquired": false,
			"buyout_bonus": 0.18,
		},
		{
			"id": "nova_tech",
			"name": "Nova Horizon Tech",
			"sector": "Technology",
			"strategy": "Innovation Pioneer",
			"strategy_desc": "Pursues aggressive R&D patents across Apex Tech Spire, competing for enterprise Technology clients.",
			"base_valuation": 1100000.0,
			"valuation": 1100000.0,
			"growth_rate": 0.029,
			"base_pressure": 0.07,
			"max_pressure": 0.09,
			"player_share": 0.0,
			"active_pressure": 0.07,
			"acquired": false,
			"buyout_bonus": 0.20,
		},
		{
			"id": "helios_cap",
			"name": "Helios Capital Corp",
			"sector": "Financial",
			"strategy": "Premium Conglomerate",
			"strategy_desc": "Dominates high-margin institutional finance; acquiring them unlocks unmatched Financial yield.",
			"base_valuation": 3200000.0,
			"valuation": 3200000.0,
			"growth_rate": 0.030,
			"base_pressure": 0.08,
			"max_pressure": 0.11,
			"player_share": 0.0,
			"active_pressure": 0.08,
			"acquired": false,
			"buyout_bonus": 0.22,
		},
	]


# --- Money Helpers ---
func can_afford(amount: float) -> bool:
	return cash + 0.001 >= amount


func add_cash(amount: float, count_as_revenue: bool = false) -> void:
	cash += amount
	if count_as_revenue and amount > 0.0:
		lifetime_revenue += amount
	cash_changed.emit(cash, amount)


func spend_cash(amount: float, count_as_expense: bool = false) -> bool:
	if amount < 0.0:
		return false
	if not can_afford(amount):
		return false
	cash -= amount
	if count_as_expense and amount > 0.0:
		lifetime_expenses += amount
	cash_changed.emit(cash, -amount)
	return true


func force_deduct_cash(amount: float, count_as_expense: bool = true) -> void:
	cash -= amount
	if count_as_expense and amount > 0.0:
		lifetime_expenses += amount
	cash_changed.emit(cash, -amount)


func add_research_points(amount: float) -> void:
	if amount == 0.0:
		return
	research_points = maxf(0.0, research_points + amount)
	research_points_changed.emit(research_points)


# --- Simulation Speed ---
func set_sim_speed(new_speed: int) -> void:
	var clamped: int = clampi(new_speed, 0, 3)
	if clamped > 0:
		_last_nonzero_speed = clamped
	if sim_speed != clamped:
		sim_speed = clamped
		speed_changed.emit(sim_speed)


func toggle_pause() -> void:
	if sim_speed == 0:
		set_sim_speed(_last_nonzero_speed)
	else:
		set_sim_speed(0)


func get_speed_multiplier() -> float:
	match sim_speed:
		0:
			return 0.0
		1:
			return 1.0
		2:
			return 2.0
		3:
			return 4.0
		_:
			return 1.0


# --- Selection & Placement ---
func select_plot(plot_id: String) -> void:
	selected_plot_id = plot_id
	selection_changed.emit(plot_id)


func set_placement_mode(business_id: String) -> void:
	placement_business_id = business_id
	placement_mode_changed.emit(business_id)


# --- Districts & Plots ---
func is_district_unlocked(district_id: String) -> bool:
	return unlocked_districts.has(district_id)


func can_unlock_district(district_id: String) -> Dictionary:
	if is_district_unlocked(district_id):
		return {"ok": false, "reason": "Already unlocked."}
	var dinfo: Dictionary = BusinessCatalog.get_district(district_id)
	if dinfo.is_empty():
		return {"ok": false, "reason": "Unknown district."}
	var min_stage: int = int(dinfo.get("min_stage", 1))
	if current_stage < min_stage:
		var sinfo: Dictionary = BusinessCatalog.get_stage_info(min_stage)
		return {"ok": false, "reason": "Requires Stage %d (%s)." % [min_stage, str(sinfo.get("title", ""))]}
	var cost: float = float(dinfo.get("unlock_cost", 0.0))
	if not can_afford(cost):
		return {"ok": false, "reason": "Need %s." % FormatUtils.money(cost)}
	return {"ok": true, "reason": "", "cost": cost}


func unlock_district(district_id: String) -> bool:
	var check: Dictionary = can_unlock_district(district_id)
	if not bool(check["ok"]):
		push_notification("District Locked", str(check["reason"]), "warning")
		AudioManager.play("error")
		return false
	var dinfo: Dictionary = BusinessCatalog.get_district(district_id)
	var cost: float = float(check["cost"])
	if not spend_cash(cost, false):
		return false
	unlocked_districts.append(district_id)
	AudioManager.play("district")
	push_notification("District Unlocked!", "%s is now open for expansion." % dinfo["name"], "success")
	var pm := get_node_or_null("/root/ProgressionManager")
	if pm != null and pm.has_method("record_progression_event"):
		pm.call("record_progression_event", "district", "Unlocked %s" % str(dinfo["name"]), "Expanded into %s for %s" % [str(dinfo["name"]), FormatUtils.money(cost)])
	district_unlocked.emit(district_id)
	state_mutated.emit()
	return true


func get_district_summary(district_id: String) -> Dictionary:
	var dinfo: Dictionary = BusinessCatalog.get_district(district_id)
	var total_plots: int = 0
	var owned_plots: int = 0
	var occupied_plots: int = 0
	var daily_rev: float = 0.0
	var daily_prof: float = 0.0
	var per_b: Dictionary = last_economy_snapshot.get("per_building", {})
	for pid in plots:
		var p: Dictionary = plots[pid]
		if str(p["district_id"]) != district_id:
			continue
		total_plots += 1
		if bool(p["owned"]):
			owned_plots += 1
		if buildings.has(pid):
			occupied_plots += 1
			if per_b.has(pid):
				daily_rev += float(per_b[pid].get("daily_revenue", 0.0))
				daily_prof += float(per_b[pid].get("daily_profit", 0.0))
	return {
		"district_id": district_id,
		"unlocked": is_district_unlocked(district_id),
		"min_stage": int(dinfo.get("min_stage", 1)),
		"unlock_cost": float(dinfo.get("unlock_cost", 0.0)),
		"total_plots": total_plots,
		"owned_plots": owned_plots,
		"occupied_plots": occupied_plots,
		"available_plots": total_plots - owned_plots,
		"empty_owned_plots": owned_plots - occupied_plots,
		"daily_revenue": daily_rev,
		"daily_profit": daily_prof,
	}


func purchase_plot(plot_id: String) -> bool:
	if not plots.has(plot_id):
		return false
	var p: Dictionary = plots[plot_id]
	if bool(p["owned"]):
		return false
	var did: String = str(p["district_id"])
	if not is_district_unlocked(did):
		push_notification("District Locked", "Unlock %s first." % BusinessCatalog.get_district(did).get("name", did), "warning")
		AudioManager.play("error")
		return false
	var price: float = float(p["price"])
	if not spend_cash(price, false):
		push_notification("Insufficient Funds", "Need %s to purchase this plot." % FormatUtils.money(price), "warning")
		AudioManager.play("error")
		return false
	p["owned"] = true
	plots[plot_id] = p
	AudioManager.play("land_buy")
	push_notification("Plot Purchased", "Acquired land in %s for %s." % [BusinessCatalog.get_district(did).get("name", ""), FormatUtils.money(price)], "info")
	plot_purchased.emit(plot_id)
	return true


# --- Building Construction, Upgrades & Demolition ---
func can_construct_on_plot(plot_id: String, business_id: String) -> Dictionary:
	if not plots.has(plot_id):
		return {"ok": false, "reason": "Invalid plot."}
	var p: Dictionary = plots[plot_id]
	var did: String = str(p["district_id"])
	if not is_district_unlocked(did):
		return {"ok": false, "reason": "District is locked."}
	if not bool(p["owned"]):
		return {"ok": false, "reason": "Purchase plot first."}
	if buildings.has(plot_id):
		return {"ok": false, "reason": "Plot already occupied."}
	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		return {"ok": false, "reason": "Unknown business."}
	if def.unlock_stage > current_stage:
		return {"ok": false, "reason": "Requires Stage %d." % def.unlock_stage}
	if not def.required_research.is_empty() and not has_research(def.required_research):
		return {"ok": false, "reason": "Requires research: %s." % def.required_research}
	if def.max_instances > 0 and count_buildings_of_type(business_id) >= def.max_instances:
		return {"ok": false, "reason": "Landmark limit reached (%d/%d)." % [def.max_instances, def.max_instances]}
	var effective_cost: float = get_effective_construction_cost(def)
	if not can_afford(effective_cost):
		return {"ok": false, "reason": "Need %s." % FormatUtils.money(effective_cost)}
	return {"ok": true, "reason": "", "cost": effective_cost}


func _get_progression_mod(method_name: String, default_val: Variant) -> Variant:
	var pm := get_node_or_null("/root/ProgressionManager")
	if pm != null and pm.has_method(method_name):
		return pm.call(method_name)
	return default_val


func get_effective_construction_cost(def: BusinessDefinition) -> float:
	var discount: float = float(_get_progression_mod("get_construction_discount", 0.0))
	return round(def.construction_cost * (1.0 - discount) / 50.0) * 50.0


func construct_building(plot_id: String, business_id: String) -> bool:
	var check: Dictionary = can_construct_on_plot(plot_id, business_id)
	if not bool(check["ok"]):
		push_notification("Cannot Build", str(check["reason"]), "warning")
		AudioManager.play("error")
		return false
	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	var cost: float = float(check["cost"])
	if not spend_cash(cost, false):
		return false
	var bdata: Dictionary = {
		"plot_id": plot_id,
		"business_id": business_id,
		"level": 1,
		"is_open": true,
		"pricing_tier": 1, # 0=Budget, 1=Standard, 2=Premium
		"constructed_day": day,
		"total_earned": 0.0,
		"last_daily_revenue": 0.0,
		"last_daily_expenses": 0.0,
		"last_daily_profit": 0.0,
		"last_efficiency": 0.0,
		"status": "Starting Up",
		"was_profitable": false,
		"alerted_loss": false,
	}
	buildings[plot_id] = bdata
	total_buildings_constructed += 1

	# Auto-assign any idle unassigned employees up to requirement
	var req: int = def.get_required_employees(1)
	if req > 0:
		var assigned: int = 0
		for emp in employees:
			if str(emp["assigned_plot_id"]).is_empty():
				emp["assigned_plot_id"] = plot_id
				assigned += 1
				if assigned >= req:
					break
		if assigned > 0:
			employees_changed.emit()

	AudioManager.play("build")
	push_notification("Construction Complete", "Built %s for %s." % [def.display_name, FormatUtils.money(cost)], "success")
	building_constructed.emit(plot_id, bdata)
	state_mutated.emit()
	return true


func upgrade_building(plot_id: String) -> bool:
	if not buildings.has(plot_id):
		return false
	var bdata: Dictionary = buildings[plot_id]
	var def: BusinessDefinition = BusinessCatalog.get_definition(str(bdata["business_id"]))
	if def == null:
		return false
	var lv: int = int(bdata["level"])
	if lv >= def.max_level:
		push_notification("Max Level", "%s is already at Landmark Level %d." % [def.display_name, def.max_level], "info")
		return false
	var discount: float = float(_get_progression_mod("get_construction_discount", 0.0))
	var cost: float = round(def.get_upgrade_cost(lv) * (1.0 - discount) / 50.0) * 50.0
	if not spend_cash(cost, false):
		push_notification("Insufficient Funds", "Need %s to upgrade %s." % [FormatUtils.money(cost), def.display_name], "warning")
		AudioManager.play("error")
		return false
	bdata["level"] = lv + 1
	buildings[plot_id] = bdata
	total_upgrades_performed += 1
	AudioManager.play("upgrade")
	push_notification("Building Upgraded!", "%s reached Level %d!" % [def.display_name, lv + 1], "success")
	building_upgraded.emit(plot_id, lv + 1)
	state_mutated.emit()
	return true


func demolish_building(plot_id: String) -> bool:
	if not buildings.has(plot_id):
		return false
	var bdata: Dictionary = buildings[plot_id]
	var def: BusinessDefinition = BusinessCatalog.get_definition(str(bdata["business_id"]))
	var refund: float = 0.0
	if def != null:
		refund = round(def.get_valuation(int(bdata["level"])) * EconomyConfig.DEMOLISH_SALVAGE_RATIO / 50.0) * 50.0
	# Unassign employees cleanly
	var changed_emp: bool = false
	for emp in employees:
		if str(emp["assigned_plot_id"]) == plot_id:
			emp["assigned_plot_id"] = ""
			changed_emp = true
	buildings.erase(plot_id)
	if refund > 0.0:
		add_cash(refund, false)
	if changed_emp:
		employees_changed.emit()
	AudioManager.play("click")
	push_notification("Building Demolished", "Recovered %s in salvage value." % FormatUtils.money(refund), "info")
	building_demolished.emit(plot_id)
	state_mutated.emit()
	return true


func set_building_open(plot_id: String, is_open: bool) -> bool:
	if not buildings.has(plot_id):
		return false
	var bdata: Dictionary = buildings[plot_id]
	if bool(bdata.get("is_open", true)) == is_open:
		return false
	bdata["is_open"] = is_open
	buildings[plot_id] = bdata
	var def: BusinessDefinition = BusinessCatalog.get_definition(str(bdata["business_id"]))
	var bname: String = def.display_name if def != null else plot_id
	AudioManager.play("click")
	push_notification(
		"Operations Resumed" if is_open else "Operations Paused",
		"%s is now %s." % [bname, "open for business" if is_open else "paused (35% standby upkeep, zero stock cost)"],
		"info"
	)
	building_operations_changed.emit(plot_id)
	state_mutated.emit()
	return true


func set_building_pricing(plot_id: String, tier: int) -> bool:
	if not buildings.has(plot_id):
		return false
	var clamped: int = clampi(tier, 0, 2)
	var bdata: Dictionary = buildings[plot_id]
	if int(bdata.get("pricing_tier", 1)) == clamped:
		return false
	bdata["pricing_tier"] = clamped
	buildings[plot_id] = bdata
	AudioManager.play("click")
	building_operations_changed.emit(plot_id)
	state_mutated.emit()
	return true


# --- Employee System ---
func get_workforce_capacity() -> int:
	var cap: int = BASE_WORKFORCE_CAP + int(_get_progression_mod("get_workforce_cap_bonus", 0))
	for pid in buildings:
		var b: Dictionary = buildings[pid]
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def != null and def.workforce_bonus > 0:
			cap += def.workforce_bonus * int(b["level"])
	return cap


func get_city_population() -> int:
	var pop: int = BASE_POPULATION + int(_get_progression_mod("get_population_bonus", 0))
	for pid in buildings:
		var b: Dictionary = buildings[pid]
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def != null and def.population_bonus > 0:
			pop += def.population_bonus * int(b["level"])
	return pop


func get_employees_for_plot(plot_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for emp in employees:
		if str(emp["assigned_plot_id"]) == plot_id:
			out.append(emp)
	return out


func get_unassigned_employees() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for emp in employees:
		if str(emp["assigned_plot_id"]).is_empty():
			out.append(emp)
	return out


func refresh_candidates(emit_sig: bool = true) -> void:
	candidates.clear()
	var max_skill: int = mini(4, 1 + current_stage)
	for i in range(6):
		var skill: int = 1 if i < 2 else randi_range(1, max_skill)
		var fname: String = FIRST_NAMES[randi() % FIRST_NAMES.size()]
		var lname: String = LAST_NAMES[randi() % LAST_NAMES.size()]
		var role: String = ROLES[randi() % ROLES.size()]
		var salary: float = round((95.0 + float(skill - 1) * 65.0 + randf_range(-10.0, 15.0)) / 5.0) * 5.0
		var hire_cost: float = round((180.0 + float(skill - 1) * 280.0) / 10.0) * 10.0
		var productivity: float = 1.0 + float(skill - 1) * EconomyConfig.SKILL_PRODUCTIVITY_STEP
		candidates.append({
			"candidate_id": "cand_%d_%d" % [day, i],
			"name": "%s %s" % [fname, lname],
			"role": role,
			"skill": skill,
			"salary": salary,
			"productivity": productivity,
			"hire_cost": hire_cost,
		})
	if emit_sig:
		candidates_changed.emit()


func hire_candidate(candidate_index: int, assign_plot_id: String = "") -> bool:
	if candidate_index < 0 or candidate_index >= candidates.size():
		return false
	if employees.size() >= get_workforce_capacity():
		push_notification("Workforce Full", "Build a Neon Residence or research HR Expansion to raise workforce capacity.", "warning")
		AudioManager.play("error")
		return false
	var cand: Dictionary = candidates[candidate_index]
	var cost: float = float(cand["hire_cost"])
	if not spend_cash(cost, false):
		push_notification("Insufficient Funds", "Need %s hiring fee." % FormatUtils.money(cost), "warning")
		AudioManager.play("error")
		return false
	var validated_plot: String = assign_plot_id
	if not validated_plot.is_empty():
		var mcap: int = get_max_staff_for_plot(validated_plot)
		if not buildings.has(validated_plot) or (mcap > 0 and get_employees_for_plot(validated_plot).size() >= mcap):
			validated_plot = ""
	var emp: Dictionary = {
		"id": "emp_%d" % _next_emp_id,
		"name": str(cand["name"]),
		"role": str(cand["role"]),
		"skill": int(cand["skill"]),
		"salary": float(cand["salary"]),
		"productivity": float(cand["productivity"]),
		"assigned_plot_id": validated_plot,
	}
	_next_emp_id += 1
	employees.append(emp)
	candidates.remove_at(candidate_index)
	if candidates.size() < 3:
		refresh_candidates(false)
	AudioManager.play("hire")
	employees_changed.emit()
	candidates_changed.emit()
	state_mutated.emit()
	return true


func get_max_staff_for_plot(plot_id: String) -> int:
	if not buildings.has(plot_id):
		return 0
	var b: Dictionary = buildings[plot_id]
	var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
	if def == null:
		return 0
	var req: int = def.get_required_employees(int(b["level"]))
	if req <= 0:
		return 0
	return maxi(req, int(ceil(float(req) * 1.25)))


func quick_hire_for_plot(plot_id: String) -> bool:
	if not buildings.has(plot_id):
		return false
	var max_staff: int = get_max_staff_for_plot(plot_id)
	if max_staff > 0 and get_employees_for_plot(plot_id).size() >= max_staff:
		push_notification("Fully Staffed", "This business is already at peak staffing capacity (%d)." % max_staff, "info")
		return false
	# First try assigning an already-hired unassigned employee (free!)
	for emp in employees:
		if str(emp["assigned_plot_id"]).is_empty():
			emp["assigned_plot_id"] = plot_id
			AudioManager.play("click")
			employees_changed.emit()
			state_mutated.emit()
			return true
	# Otherwise hire the cheapest available candidate directly into this building
	if candidates.is_empty():
		refresh_candidates(false)
	var best_idx: int = 0
	var lowest_cost: float = 1e12
	for i in range(candidates.size()):
		var c: float = float(candidates[i]["hire_cost"])
		if c < lowest_cost:
			lowest_cost = c
			best_idx = i
	return hire_candidate(best_idx, plot_id)


func assign_employee(emp_id: String, plot_id: String) -> bool:
	var target_emp: Dictionary = {}
	for emp in employees:
		if str(emp["id"]) == emp_id:
			target_emp = emp
			break
	if target_emp.is_empty():
		return false
	var cur_pid: String = str(target_emp.get("assigned_plot_id", ""))
	if cur_pid == plot_id:
		return false
	if not plot_id.is_empty():
		if not buildings.has(plot_id):
			return false
		var max_staff: int = get_max_staff_for_plot(plot_id)
		if max_staff > 0 and get_employees_for_plot(plot_id).size() >= max_staff:
			push_notification("Staffing Full", "This business is already at peak staffing capacity (%d)." % max_staff, "warning")
			AudioManager.play("error")
			return false
	target_emp["assigned_plot_id"] = plot_id
	AudioManager.play("click")
	employees_changed.emit()
	state_mutated.emit()
	return true


func get_role_match_bonus(emp: Dictionary, category: String) -> float:
	var role: String = str(emp.get("role", ""))
	var sectors: Array = EconomyConfig.ROLE_SECTOR_MATCH.get(role, [])
	if sectors.has("ALL"):
		return EconomyConfig.SHIFT_MANAGER_BONUS
	if sectors.has(category):
		return EconomyConfig.ROLE_MATCH_BONUS
	return 0.0


func count_role_matched_employees() -> int:
	var matched: int = 0
	for emp in employees:
		var pid: String = str(emp.get("assigned_plot_id", ""))
		if pid.is_empty() or not buildings.has(pid):
			continue
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(buildings[pid]["business_id"]))
		if def != null and get_role_match_bonus(emp, def.category) > 0.001:
			matched += 1
	return matched


func unassign_one_from_plot(plot_id: String) -> void:
	for i in range(employees.size() - 1, -1, -1):
		if str(employees[i]["assigned_plot_id"]) == plot_id:
			employees[i]["assigned_plot_id"] = ""
			AudioManager.play("click")
			employees_changed.emit()
			state_mutated.emit()
			return


func train_employee(emp_id: String) -> bool:
	for emp in employees:
		if str(emp["id"]) == emp_id:
			var sk: int = int(emp["skill"])
			if sk >= 5:
				push_notification("Master Level", "%s is already at max Skill 5." % emp["name"], "info")
				return false
			var cost: float = float(sk) * 650.0
			if not spend_cash(cost, false):
				push_notification("Insufficient Funds", "Training costs %s." % FormatUtils.money(cost), "warning")
				AudioManager.play("error")
				return false
			emp["skill"] = sk + 1
			emp["productivity"] = 1.0 + float(sk) * EconomyConfig.SKILL_PRODUCTIVITY_STEP
			emp["salary"] = round(float(emp["salary"]) * 1.18 / 5.0) * 5.0
			total_employees_trained += 1
			AudioManager.play("upgrade")
			push_notification("Employee Trained", "%s promoted to Skill %d!" % [emp["name"], sk + 1], "success")
			employees_changed.emit()
			state_mutated.emit()
			return true
	return false


func fire_employee(emp_id: String) -> void:
	for i in range(employees.size()):
		if str(employees[i]["id"]) == emp_id:
			employees.remove_at(i)
			AudioManager.play("click")
			employees_changed.emit()
			state_mutated.emit()
			return


# --- Loans & Financial Management ---
func get_max_loan() -> float:
	var val: float = get_total_valuation()
	return maxf(15000.0, round(val * 0.6 / 1000.0) * 1000.0)


func get_daily_loan_interest_rate() -> float:
	var base_rate: float = EconomyConfig.BASE_LOAN_INTEREST_DAILY
	# Banks and Financial research reduce interest
	var banks: int = count_buildings_of_type("bank")
	base_rate -= float(banks) * 0.0025
	base_rate -= float(_get_progression_mod("get_loan_rate_reduction", 0.0))
	return maxf(EconomyConfig.MIN_LOAN_INTEREST_DAILY, base_rate)


func take_loan(amount: float) -> bool:
	if amount <= 0.0:
		return false
	if loan_balance + amount > get_max_loan():
		push_notification("Credit Limit", "Loan exceeds max credit line of %s." % FormatUtils.money(get_max_loan()), "warning")
		AudioManager.play("error")
		return false
	loan_balance += amount
	add_cash(amount, false)
	AudioManager.play("cash")
	push_notification("Loan Approved", "Borrowed %s at %.2f%%/day interest." % [FormatUtils.money(amount), get_daily_loan_interest_rate() * 100.0], "info")
	state_mutated.emit()
	return true


func repay_loan(amount: float) -> bool:
	if loan_balance <= 0.0 or amount <= 0.0:
		return false
	var pay: float = minf(amount, loan_balance)
	if not spend_cash(pay, false):
		push_notification("Insufficient Cash", "Need %s to make repayment." % FormatUtils.money(pay), "warning")
		AudioManager.play("error")
		return false
	loan_balance = maxf(0.0, loan_balance - pay)
	AudioManager.play("click")
	push_notification("Loan Repaid", "Repaid %s. Remaining debt: %s." % [FormatUtils.money(pay), FormatUtils.money(loan_balance)], "success")
	state_mutated.emit()
	return true


# --- Valuation & Helper Queries ---
func get_business_assets_value() -> float:
	var total: float = 0.0
	for pid in buildings:
		var b: Dictionary = buildings[pid]
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def != null:
			total += def.get_valuation(int(b["level"]))
	for pid in plots:
		var p: Dictionary = plots[pid]
		if bool(p["owned"]):
			total += float(p["price"])
	return total


func get_total_valuation() -> float:
	# Empire Net Worth = Cash + Assets + Capitalized Daily Profit (8x) - Debt
	var daily_profit: float = maxf(0.0, float(last_economy_snapshot.get("net_profit", 0.0)))
	return maxf(0.0, cash + get_business_assets_value() + daily_profit * EconomyConfig.CAPITALIZED_PROFIT_VALUATION_MULT - loan_balance)


func count_buildings_of_type(business_id: String) -> int:
	var n: int = 0
	for pid in buildings:
		if str(buildings[pid]["business_id"]) == business_id:
			n += 1
	return n


func count_buildings_in_category(category: String) -> int:
	var n: int = 0
	for pid in buildings:
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(buildings[pid]["business_id"]))
		if def != null and def.category == category:
			n += 1
	return n


func count_distinct_categories() -> int:
	var cats: Dictionary = {}
	for pid in buildings:
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(buildings[pid]["business_id"]))
		if def != null:
			cats[def.category] = true
	return cats.size()


func count_profitable_buildings() -> int:
	var n: int = 0
	var per_b: Dictionary = last_economy_snapshot.get("per_building", {})
	for pid in buildings:
		var b: Dictionary = buildings[pid]
		if not bool(b.get("is_open", true)):
			continue
		var prof: float = float(per_b[pid].get("daily_profit", 0.0)) if per_b.has(pid) else float(b.get("last_daily_profit", 0.0))
		if prof > 0.0:
			n += 1
	return n


func has_research(research_id: String) -> bool:
	return unlocked_research.has(research_id)


func push_notification(title: String, body: String, kind: String = "info") -> void:
	notification_pushed.emit(title, body, kind)


# --- Serialization ---
func to_save_dict() -> Dictionary:
	var owned_plot_ids: Array[String] = []
	for pid in plots:
		if bool(plots[pid]["owned"]):
			owned_plot_ids.append(pid)

	var saved_buildings: Array[Dictionary] = []
	for pid in buildings:
		saved_buildings.append(buildings[pid].duplicate(true))

	return {
		"cash": cash,
		"lifetime_revenue": lifetime_revenue,
		"lifetime_expenses": lifetime_expenses,
		"peak_daily_profit": peak_daily_profit,
		"total_buildings_constructed": total_buildings_constructed,
		"total_upgrades_performed": total_upgrades_performed,
		"total_employees_trained": total_employees_trained,
		"loan_balance": loan_balance,
		"day": day,
		"hour": hour,
		"sim_speed": sim_speed,
		"current_stage": current_stage,
		"research_points": research_points,
		"unlocked_districts": unlocked_districts.duplicate(),
		"owned_plot_ids": owned_plot_ids,
		"buildings": saved_buildings,
		"employees": employees.duplicate(true),
		"next_emp_id": _next_emp_id,
		"unlocked_research": unlocked_research.duplicate(),
		"active_research": active_research.duplicate(true),
		"completed_objectives": completed_objectives.duplicate(),
		"claimed_objectives": claimed_objectives.duplicate(),
		"unlocked_achievements": unlocked_achievements.duplicate(),
		"progression_history": progression_history.duplicate(true),
		"daily_history": daily_history.duplicate(true),
		"active_event": active_event.duplicate(true),
		"active_contracts": active_contracts.duplicate(true),
		"rivals": rivals.duplicate(true),
		"rival_feed": rival_feed.duplicate(),
		"onboarding_dismissed": onboarding_dismissed,
	}


func validate_save_dict(data: Dictionary) -> Dictionary:
	if not data.has("cash") or not data.has("day"):
		return {"ok": false, "reason": "Save payload missing required 'cash' or 'day' fields."}
	var raw_cash = data["cash"]
	if not (raw_cash is float or raw_cash is int):
		return {"ok": false, "reason": "Invalid 'cash' field type."}
	var cash_f: float = float(raw_cash)
	if is_nan(cash_f) or is_inf(cash_f):
		return {"ok": false, "reason": "Corrupted non-finite cash value."}
	var raw_day = data["day"]
	if not (raw_day is float or raw_day is int) or int(raw_day) < 1:
		return {"ok": false, "reason": "Invalid 'day' value."}
	if data.has("buildings") and not (data["buildings"] is Array):
		return {"ok": false, "reason": "Invalid 'buildings' collection."}
	if data.has("employees") and not (data["employees"] is Array):
		return {"ok": false, "reason": "Invalid 'employees' collection."}
	if data.has("unlocked_districts") and not (data["unlocked_districts"] is Array):
		return {"ok": false, "reason": "Invalid 'unlocked_districts' collection."}
	if data.has("active_research") and not (data["active_research"] is Dictionary):
		return {"ok": false, "reason": "Invalid 'active_research' payload."}
	return {"ok": true, "reason": ""}


func from_save_dict(data: Dictionary) -> bool:
	var vcheck: Dictionary = validate_save_dict(data)
	if not bool(vcheck["ok"]):
		return false
	# Full clean reset AFTER validation passes so corrupted saves never wipe live state!
	new_game(false)

	cash = float(data.get("cash", STARTING_CASH))
	lifetime_revenue = maxf(0.0, float(data.get("lifetime_revenue", 0.0)))
	lifetime_expenses = maxf(0.0, float(data.get("lifetime_expenses", 0.0)))
	peak_daily_profit = float(data.get("peak_daily_profit", 0.0))
	total_buildings_constructed = maxi(0, int(data.get("total_buildings_constructed", 0)))
	total_upgrades_performed = maxi(0, int(data.get("total_upgrades_performed", 0)))
	total_employees_trained = maxi(0, int(data.get("total_employees_trained", 0)))
	loan_balance = maxf(0.0, float(data.get("loan_balance", 0.0)))

	day = maxi(1, int(data.get("day", 1)))
	hour = clampf(float(data.get("hour", 8.0)), 0.0, 23.99)
	sim_speed = clampi(int(data.get("sim_speed", 1)), 0, 3)
	current_stage = clampi(int(data.get("current_stage", 1)), 1, 6)
	research_points = maxf(0.0, float(data.get("research_points", 0.0)))
	onboarding_dismissed = bool(data.get("onboarding_dismissed", false))

	unlocked_districts.clear()
	for d in data.get("unlocked_districts", ["neon_quarter"]):
		var ds: String = str(d)
		if BusinessCatalog.DISTRICTS.has(ds) and not unlocked_districts.has(ds):
			unlocked_districts.append(ds)
	if not unlocked_districts.has("neon_quarter"):
		unlocked_districts.append("neon_quarter")

	for pid in plots:
		plots[pid]["owned"] = false
	for pid_raw in data.get("owned_plot_ids", ["neon_quarter_0_0"]):
		var pid: String = str(pid_raw)
		if plots.has(pid):
			plots[pid]["owned"] = true

	buildings.clear()
	for b_raw in data.get("buildings", []):
		if b_raw is Dictionary:
			var pid: String = str(b_raw.get("plot_id", ""))
			var bid: String = str(b_raw.get("business_id", ""))
			if plots.has(pid) and BusinessCatalog.get_definition(bid) != null:
				plots[pid]["owned"] = true
				var bcopy: Dictionary = b_raw.duplicate(true)
				bcopy["level"] = clampi(int(bcopy.get("level", 1)), 1, 5)
				bcopy["is_open"] = bool(bcopy.get("is_open", true))
				bcopy["pricing_tier"] = clampi(int(bcopy.get("pricing_tier", 1)), 0, 2)
				buildings[pid] = bcopy

	employees.clear()
	var seen_emp: Dictionary = {}
	for e_raw in data.get("employees", []):
		if e_raw is Dictionary:
			var eid: String = str(e_raw.get("id", ""))
			if eid.is_empty() or seen_emp.has(eid):
				continue
			seen_emp[eid] = true
			var ecopy: Dictionary = e_raw.duplicate(true)
			ecopy["skill"] = clampi(int(ecopy.get("skill", 1)), 1, 5)
			ecopy["salary"] = maxf(25.0, float(ecopy.get("salary", 95.0)))
			ecopy["productivity"] = clampf(float(ecopy.get("productivity", 1.0 + float(int(ecopy["skill"]) - 1) * EconomyConfig.SKILL_PRODUCTIVITY_STEP)), 0.5, EconomyConfig.MAX_EMPLOYEE_PRODUCTIVITY)
			var ap: String = str(ecopy.get("assigned_plot_id", ""))
			if not ap.is_empty() and not buildings.has(ap):
				ecopy["assigned_plot_id"] = ""
			employees.append(ecopy)
	_next_emp_id = maxi(int(data.get("next_emp_id", employees.size() + 1)), employees.size() + 1)

	var pm := get_node_or_null("/root/ProgressionManager")
	unlocked_research.clear()
	for r in data.get("unlocked_research", []):
		var rs: String = str(r)
		if rs.is_empty() or unlocked_research.has(rs):
			continue
		if pm != null and pm.has_method("get_research_item") and (pm.call("get_research_item", rs) as Dictionary).is_empty():
			continue
		unlocked_research.append(rs)

	active_research = {}
	var ar_raw = data.get("active_research", {})
	if ar_raw is Dictionary and not ar_raw.is_empty():
		var arid: String = str(ar_raw.get("id", ""))
		var valid_ar: bool = (not arid.is_empty() and not unlocked_research.has(arid))
		if valid_ar and pm != null and pm.has_method("get_research_item"):
			valid_ar = not (pm.call("get_research_item", arid) as Dictionary).is_empty()
		if valid_ar:
			active_research = {
				"id": arid,
				"hours_required": maxf(1.0, float(ar_raw.get("hours_required", 12.0))),
				"hours_done": clampf(float(ar_raw.get("hours_done", 0.0)), 0.0, maxf(1.0, float(ar_raw.get("hours_required", 12.0)))),
				"started_day": maxi(1, int(ar_raw.get("started_day", day))),
				"paid_cash": maxf(0.0, float(ar_raw.get("paid_cash", 0.0))),
				"paid_rp": maxf(0.0, float(ar_raw.get("paid_rp", 0.0))),
			}

	completed_objectives.clear()
	for o in data.get("completed_objectives", []):
		var os: String = str(o)
		if not os.is_empty() and not completed_objectives.has(os):
			completed_objectives.append(os)

	claimed_objectives.clear()
	for o in data.get("claimed_objectives", []):
		var os: String = str(o)
		if not os.is_empty() and not claimed_objectives.has(os):
			claimed_objectives.append(os)

	unlocked_achievements.clear()
	for a in data.get("unlocked_achievements", []):
		var as_id: String = str(a)
		if not as_id.is_empty() and not unlocked_achievements.has(as_id):
			unlocked_achievements.append(as_id)

	progression_history.clear()
	for ph in data.get("progression_history", []):
		if ph is Dictionary:
			progression_history.append(ph.duplicate(true))

	daily_history.clear()
	for h in data.get("daily_history", []):
		if h is Dictionary:
			daily_history.append(h.duplicate(true))

	var ev = data.get("active_event", {})
	active_event = ev.duplicate(true) if ev is Dictionary else {}

	active_contracts.clear()
	for c in data.get("active_contracts", []):
		if c is Dictionary:
			active_contracts.append(c.duplicate(true))

	# Hydrate saved rivals onto canonical profiles so v1 saves cleanly gain Phase 15 strategy fields & nova_tech!
	var saved_rivals = data.get("rivals", [])
	if saved_rivals is Array and saved_rivals.size() > 0:
		var saved_map: Dictionary = {}
		for rv in saved_rivals:
			if rv is Dictionary and not str(rv.get("id", "")).is_empty():
				saved_map[str(rv["id"])] = rv
		for i in range(rivals.size()):
			var rid: String = str(rivals[i]["id"])
			if saved_map.has(rid):
				var srv: Dictionary = saved_map[rid]
				rivals[i]["valuation"] = maxf(float(rivals[i]["base_valuation"]), float(srv.get("valuation", rivals[i]["valuation"])))
				rivals[i]["acquired"] = bool(srv.get("acquired", false))
				if bool(rivals[i]["acquired"]):
					rivals[i]["active_pressure"] = 0.0

	rival_feed.clear()
	for rf in data.get("rival_feed", []):
		rival_feed.append(str(rf))

	refresh_candidates(false)
	game_loaded.emit()
	state_mutated.emit()
	cash_changed.emit(cash, 0.0)
	time_updated.emit(day, hour)
	speed_changed.emit(sim_speed)
	employees_changed.emit()
	candidates_changed.emit()
	rivals_updated.emit()
	contracts_updated.emit()
	objective_updated.emit()
	research_progress_changed.emit(active_research)
	progression_history_changed.emit()
	market_event_changed.emit(active_event)
	return true
