extends Node

## Manages Research Tree, Progression Stages, Dynamic Objectives, Achievements,
## Random Economic Events, Special Contracts, and AI Rival Corporations.

const RESEARCH_CATEGORIES: Array[String] = [
	"Business Efficiency",
	"Manufacturing",
	"Logistics",
	"Marketing",
	"Automation",
	"Advanced Architecture",
	"Financial Management",
]

var research_catalog: Array[Dictionary] = []
var objectives_catalog: Array[Dictionary] = []
var achievements_catalog: Array[Dictionary] = []

const MARKET_EVENTS: Array[Dictionary] = [
	{
		"id": "tech_boom",
		"title": "AI Innovation Boom",
		"desc": "Venture capital floods Neon Nexus! Technology & Financial revenue +25%.",
		"duration_days": 4,
		"category_bonus": {"Technology": 0.25, "Financial": 0.25},
		"demand_mod": 0.08,
		"cost_mod": 0.0,
		"kind": "success",
	},
	{
		"id": "neon_festival",
		"title": "Neon Lights Festival",
		"desc": "Tourists pack the streets! Food, Retail & Entertainment demand +22%.",
		"duration_days": 3,
		"category_bonus": {"Food": 0.22, "Retail": 0.22, "Entertainment": 0.28},
		"demand_mod": 0.15,
		"cost_mod": 0.0,
		"kind": "success",
	},
	{
		"id": "supply_crunch",
		"title": "Global Supply Crunch",
		"desc": "Raw material costs spike +18%. Industrial plants enjoy +20% pricing power!",
		"duration_days": 3,
		"category_bonus": {"Industrial": 0.20},
		"demand_mod": -0.05,
		"cost_mod": 0.18,
		"kind": "warning",
	},
	{
		"id": "energy_rebate",
		"title": "Green Grid Rebate",
		"desc": "City council subsidizes clean power: all operating costs reduced by 15%.",
		"duration_days": 4,
		"category_bonus": {},
		"demand_mod": 0.05,
		"cost_mod": -0.15,
		"kind": "info",
	},
	{
		"id": "vip_summit",
		"title": "Billionaire Expo Summit",
		"desc": "Global VIPs arrive in town! All business revenues surge +18%.",
		"duration_days": 3,
		"category_bonus": {},
		"demand_mod": 0.18,
		"cost_mod": 0.0,
		"kind": "success",
	},
	{
		"id": "market_cooling",
		"title": "Brief Market Dip",
		"desc": "Consumer spending cools temporarily (-12% demand). Great time to invest & upgrade.",
		"duration_days": 3,
		"category_bonus": {},
		"demand_mod": -0.12,
		"cost_mod": -0.05,
		"kind": "warning",
	},
]


func _ready() -> void:
	_init_research_tree()
	_init_objectives()
	_init_achievements()
	GameState.state_mutated.connect(evaluate_all)


func _init_research_tree() -> void:
	research_catalog = [
		# --- Business Efficiency ---
		{
			"id": "lean_ops",
			"name": "Lean Operations",
			"category": "Business Efficiency",
			"cost_cash": 4500.0, "cost_rp": 15.0, "duration_hours": 12.0,
			"prereqs": [],
			"effect_text": "-10% operating maintenance & +8% revenue across all businesses.",
			"mods": {"revenue_mult": 0.08, "cost_reduction": 0.10},
		},
		{
			"id": "hr_academy",
			"name": "Corporate HR Academy",
			"category": "Business Efficiency",
			"cost_cash": 18000.0, "cost_rp": 40.0, "duration_hours": 24.0,
			"prereqs": ["lean_ops"],
			"effect_text": "+12 Workforce Capacity & +12% employee productivity.",
			"mods": {"workforce_cap": 12, "staff_prod": 0.12},
		},
		{
			"id": "executive_synergy",
			"name": "Executive Synergy Suite",
			"category": "Business Efficiency",
			"cost_cash": 95000.0, "cost_rp": 120.0, "duration_hours": 36.0,
			"prereqs": ["hr_academy"],
			"effect_text": "+18% empire-wide revenue & +20 Workforce Capacity.",
			"mods": {"revenue_mult": 0.18, "workforce_cap": 20},
		},
		# --- Manufacturing ---
		{
			"id": "smart_fabrication",
			"name": "Smart Fabrication",
			"category": "Manufacturing",
			"cost_cash": 12000.0, "cost_rp": 25.0, "duration_hours": 16.0,
			"prereqs": [],
			"effect_text": "+25% Industrial output & revenue; -10% resource costs.",
			"mods": {"industrial_mult": 0.25, "resource_discount": 0.10},
		},
		{
			"id": "nanoscale_assembly",
			"name": "Nanoscale Assembly",
			"category": "Manufacturing",
			"cost_cash": 85000.0, "cost_rp": 110.0, "duration_hours": 30.0,
			"prereqs": ["smart_fabrication"],
			"effect_text": "+35% Industrial revenue & -18% resource costs citywide.",
			"mods": {"industrial_mult": 0.35, "resource_discount": 0.18},
		},
		# --- Logistics ---
		{
			"id": "drone_delivery",
			"name": "Autonomous Drone Delivery",
			"category": "Logistics",
			"cost_cash": 14000.0, "cost_rp": 30.0, "duration_hours": 16.0,
			"prereqs": [],
			"effect_text": "+15% citywide supply chain & distribution efficiency.",
			"mods": {"logistics_bonus": 0.15},
		},
		{
			"id": "hyperloop_freight",
			"name": "Hyperloop Freight Grid",
			"category": "Logistics",
			"cost_cash": 120000.0, "cost_rp": 135.0, "duration_hours": 36.0,
			"prereqs": ["drone_delivery"],
			"effect_text": "+25% distribution efficiency & +15% Retail/Food revenue.",
			"mods": {"logistics_bonus": 0.25, "retail_food_mult": 0.15},
		},
		# --- Marketing ---
		{
			"id": "holo_billboards",
			"name": "Holographic Billboards",
			"category": "Marketing",
			"cost_cash": 7500.0, "cost_rp": 20.0, "duration_hours": 12.0,
			"prereqs": [],
			"effect_text": "+15% customer demand & +200 virtual city visitors.",
			"mods": {"demand_bonus": 0.15, "pop_bonus": 200},
		},
		{
			"id": "neural_branding",
			"name": "Global Brand Dominance",
			"category": "Marketing",
			"cost_cash": 75000.0, "cost_rp": 95.0, "duration_hours": 30.0,
			"prereqs": ["holo_billboards"],
			"effect_text": "+25% customer demand & +500 city visitors.",
			"mods": {"demand_bonus": 0.25, "pop_bonus": 500},
		},
		# --- Automation ---
		{
			"id": "pos_automation",
			"name": "Smart POS & Kiosks",
			"category": "Automation",
			"cost_cash": 16000.0, "cost_rp": 35.0, "duration_hours": 18.0,
			"prereqs": [],
			"effect_text": "+20% baseline autonomous efficiency even when understaffed.",
			"mods": {"automation_floor": 0.20},
		},
		{
			"id": "ai_workforce",
			"name": "AI Autonomous Operations",
			"category": "Automation",
			"cost_cash": 140000.0, "cost_rp": 150.0, "duration_hours": 36.0,
			"prereqs": ["pos_automation"],
			"effect_text": "+35% autonomous efficiency & -15% salary overhead.",
			"mods": {"automation_floor": 0.35, "salary_discount": 0.15},
		},
		{
			"id": "quantum_singularity",
			"name": "Quantum Empire Core",
			"category": "Automation",
			"cost_cash": 650000.0, "cost_rp": 350.0, "duration_hours": 48.0,
			"prereqs": ["ai_workforce", "executive_synergy"],
			"effect_text": "+45% revenue across ALL sectors & +50% Research Point generation!",
			"mods": {"revenue_mult": 0.45, "rp_mult": 0.50},
		},
		# --- Advanced Architecture ---
		{
			"id": "modular_prefab",
			"name": "Modular Prefab Construction",
			"category": "Advanced Architecture",
			"cost_cash": 10000.0, "cost_rp": 20.0, "duration_hours": 12.0,
			"prereqs": [],
			"effect_text": "-12% construction & upgrade costs on all buildings.",
			"mods": {"construction_discount": 0.12},
		},
		{
			"id": "arcology_engineering",
			"name": "Neo-Arcology Engineering",
			"category": "Advanced Architecture",
			"cost_cash": 110000.0, "cost_rp": 120.0, "duration_hours": 30.0,
			"prereqs": ["modular_prefab"],
			"effect_text": "-15% more build/upgrade cost & +20% revenue for Level 3+ buildings.",
			"mods": {"construction_discount": 0.15, "high_level_bonus": 0.20},
		},
		# --- Financial Management ---
		{
			"id": "smart_accounting",
			"name": "Algorithmic Accounting",
			"category": "Financial Management",
			"cost_cash": 9000.0, "cost_rp": 20.0, "duration_hours": 12.0,
			"prereqs": [],
			"effect_text": "-8% operating costs & -0.4% daily loan interest rate.",
			"mods": {"cost_reduction": 0.08, "loan_rate_reduction": 0.004},
		},
		{
			"id": "venture_syndicate",
			"name": "Venture Capital Syndicate",
			"category": "Financial Management",
			"cost_cash": 160000.0, "cost_rp": 140.0, "duration_hours": 36.0,
			"prereqs": ["smart_accounting"],
			"effect_text": "+25% Financial sector yield & +12% empire-wide revenue.",
			"mods": {"financial_mult": 0.25, "revenue_mult": 0.12, "loan_rate_reduction": 0.005},
		},
	]


func _init_objectives() -> void:
	objectives_catalog = [
		{
			"id": "obj_first_biz",
			"title": "Open For Business",
			"desc": "Construct your first business on your starter plot.",
			"reward_cash": 2500.0, "reward_rp": 10.0,
			"target": 1.0, "type": "buildings_count",
		},
		{
			"id": "obj_first_hire",
			"title": "Build Your Team",
			"desc": "Hire and employ at least 2 workers.",
			"reward_cash": 2000.0, "reward_rp": 10.0,
			"target": 2.0, "type": "employees_count",
		},
		{
			"id": "obj_positive_profit",
			"title": "In The Green",
			"desc": "Reach at least +$1,000 net profit per day.",
			"reward_cash": 3500.0, "reward_rp": 15.0,
			"target": 1000.0, "type": "daily_profit",
		},
		{
			"id": "obj_three_biz",
			"title": "Growing Portfolio",
			"desc": "Operate 3 businesses simultaneously.",
			"reward_cash": 6000.0, "reward_rp": 20.0,
			"target": 3.0, "type": "buildings_count",
		},
		{
			"id": "obj_upgrade_one",
			"title": "Level Up Architecture",
			"desc": "Upgrade any business to Level 2 or higher.",
			"reward_cash": 5000.0, "reward_rp": 15.0,
			"target": 2.0, "type": "max_building_level",
		},
		{
			"id": "obj_cash_25k",
			"title": "First Capital Reserve",
			"desc": "Accumulate $25,000 in available cash.",
			"reward_cash": 5000.0, "reward_rp": 20.0,
			"target": 25000.0, "type": "cash",
		},
		{
			"id": "obj_unlock_district",
			"title": "City Expansion",
			"desc": "Unlock a second city district.",
			"reward_cash": 12000.0, "reward_rp": 30.0,
			"target": 2.0, "type": "districts_unlocked",
		},
		{
			"id": "obj_industrial",
			"title": "Supply Chain Pioneer",
			"desc": "Construct your first Industrial facility (Farm, Factory, or Warehouse).",
			"reward_cash": 10000.0, "reward_rp": 25.0,
			"target": 1.0, "type": "industrial_count",
		},
		{
			"id": "obj_ten_workers",
			"title": "Major Employer",
			"desc": "Employ 10 workers across your empire.",
			"reward_cash": 15000.0, "reward_rp": 30.0,
			"target": 10.0, "type": "employees_count",
		},
		{
			"id": "obj_research_3",
			"title": "R&D Breakthrough",
			"desc": "Unlock 3 technologies in the Research Tree.",
			"reward_cash": 20000.0, "reward_rp": 40.0,
			"target": 3.0, "type": "research_count",
		},
		{
			"id": "obj_rev_100k",
			"title": "Six-Figure Revenue",
			"desc": "Generate $100,000 in lifetime revenue.",
			"reward_cash": 25000.0, "reward_rp": 45.0,
			"target": 100000.0, "type": "lifetime_revenue",
		},
		{
			"id": "obj_tech_district",
			"title": "Silicon Horizon",
			"desc": "Unlock the Apex Tech Spire district.",
			"reward_cash": 75000.0, "reward_rp": 80.0,
			"target": 1.0, "type": "has_apex_spire",
		},
		{
			"id": "obj_landmark",
			"title": "Landmark Architect",
			"desc": "Upgrade any building to Landmark Level 5.",
			"reward_cash": 150000.0, "reward_rp": 100.0,
			"target": 5.0, "type": "max_building_level",
		},
		{
			"id": "obj_billionaire",
			"title": "Neon Nexus Billionaire",
			"desc": "Reach Stage 5 (Business Magnate) with $6M+ empire valuation!",
			"reward_cash": 1000000.0, "reward_rp": 250.0,
			"target": 5.0, "type": "stage",
		},
		{
			"id": "obj_diversify_3",
			"title": "Diversified Portfolio",
			"desc": "Operate active businesses across at least 3 distinct industry categories.",
			"reward_cash": 8000.0, "reward_rp": 25.0,
			"target": 3.0, "type": "categories_count",
		},
		{
			"id": "obj_logistics_chain",
			"title": "Integrated Supply Chain",
			"desc": "Operate a Logistics Warehouse supporting at least 2 Retail or Food outlets.",
			"reward_cash": 14000.0, "reward_rp": 35.0,
			"target": 1.0, "type": "logistics_chain_ready",
		},
		{
			"id": "obj_role_specialists",
			"title": "Specialist Placement",
			"desc": "Assign 3 employees to businesses matching their specialty role.",
			"reward_cash": 9000.0, "reward_rp": 25.0,
			"target": 3.0, "type": "role_matched_count",
		},
		{
			"id": "obj_rival_buyout",
			"title": "Market Consolidation",
			"desc": "Acquire a Rival Corporation to eliminate competitive pressure.",
			"reward_cash": 50000.0, "reward_rp": 75.0,
			"target": 1.0, "type": "rivals_acquired",
		},
	]


func _init_achievements() -> void:
	achievements_catalog = [
		{"id": "ach_startup", "title": "First Bricks", "desc": "Construct your very first business.", "check": "buildings_count", "target": 1.0},
		{"id": "ach_mogul", "title": "City Developer", "desc": "Own 10 active businesses at once.", "check": "buildings_count", "target": 10.0},
		{"id": "ach_skyline", "title": "Skyline Master", "desc": "Upgrade a business to Level 5 Landmark.", "check": "max_building_level", "target": 5.0},
		{"id": "ach_millionaire", "title": "Liquid Millionaire", "desc": "Hold $1,000,000 in available cash.", "check": "cash", "target": 1000000.0},
		{"id": "ach_profit_50k", "title": "Cash Machine", "desc": "Earn $50,000+ net profit in a single day.", "check": "daily_profit", "target": 50000.0},
		{"id": "ach_researcher", "title": "Futurist Visionary", "desc": "Unlock 8 technologies in the Research Tree.", "check": "research_count", "target": 8.0},
		{"id": "ach_all_districts", "title": "Master of Neon Nexus", "desc": "Unlock all 4 city districts.", "check": "districts_unlocked", "target": 4.0},
		{"id": "ach_acquirer", "title": "Hostile Takeover", "desc": "Acquire a Rival Corporation.", "check": "rivals_acquired", "target": 1.0},
		{"id": "ach_trainer", "title": "Talent Incubator", "desc": "Train employees 5 times.", "check": "employees_trained", "target": 5.0},
		{"id": "ach_corp_hq", "title": "Crown Jewel", "desc": "Construct the Corporate HQ skyscraper.", "check": "has_corp_hq", "target": 1.0},
		{"id": "ach_billionaire", "title": "Billionaire Mogul", "desc": "Reach Billionaire Stage 5.", "check": "stage", "target": 5.0},
		{"id": "ach_legend", "title": "Economic Legend", "desc": "Reach Economic Legend Stage 6.", "check": "stage", "target": 6.0},
	]


# --- Research State, Timed Simulation Projects & Instant Unlocking ---
func get_research_item(research_id: String) -> Dictionary:
	for item in research_catalog:
		if str(item["id"]) == research_id:
			return item
	return {}


func get_research_state(research_id: String) -> String:
	if GameState.has_research(research_id):
		return "completed"
	if not GameState.active_research.is_empty() and str(GameState.active_research.get("id", "")) == research_id:
		return "in_progress"
	var item: Dictionary = get_research_item(research_id)
	if item.is_empty():
		return "locked"
	for prereq in item["prereqs"]:
		if not GameState.has_research(str(prereq)):
			return "locked"
	return "available"


func can_unlock_research(research_id: String) -> Dictionary:
	if GameState.has_research(research_id):
		return {"ok": false, "reason": "Already unlocked."}
	var item: Dictionary = get_research_item(research_id)
	if item.is_empty():
		return {"ok": false, "reason": "Unknown technology."}
	for prereq in item["prereqs"]:
		if not GameState.has_research(str(prereq)):
			var pitem: Dictionary = get_research_item(str(prereq))
			return {"ok": false, "reason": "Requires: %s" % pitem.get("name", prereq)}
	var cost_cash: float = float(item["cost_cash"])
	var cost_rp: float = float(item["cost_rp"])
	if GameState.research_points + 0.01 < cost_rp:
		return {"ok": false, "reason": "Need %d RP." % int(cost_rp)}
	if not GameState.can_afford(cost_cash):
		return {"ok": false, "reason": "Need %s." % FormatUtils.money(cost_cash)}
	return {"ok": true, "reason": ""}


func can_start_research(research_id: String) -> Dictionary:
	if not GameState.active_research.is_empty():
		var cur_id: String = str(GameState.active_research.get("id", ""))
		if cur_id == research_id:
			return {"ok": false, "reason": "Research already in progress."}
		var cur_item: Dictionary = get_research_item(cur_id)
		return {"ok": false, "reason": "Busy researching %s." % str(cur_item.get("name", cur_id))}
	return can_unlock_research(research_id)


func start_research(research_id: String) -> bool:
	var check: Dictionary = can_start_research(research_id)
	if not bool(check["ok"]):
		GameState.push_notification("Research Unavailable", str(check["reason"]), "warning")
		AudioManager.play("error")
		return false
	var item: Dictionary = get_research_item(research_id)
	var cost_cash: float = float(item["cost_cash"])
	var cost_rp: float = float(item["cost_rp"])
	if not GameState.spend_cash(cost_cash, false):
		return false
	GameState.add_research_points(-cost_rp)
	var dur: float = maxf(1.0, float(item.get("duration_hours", 12.0)))
	GameState.active_research = {
		"id": research_id,
		"hours_required": dur,
		"hours_done": 0.0,
		"started_day": GameState.day,
		"paid_cash": cost_cash,
		"paid_rp": cost_rp,
	}
	AudioManager.play("click")
	GameState.push_notification("Research Started", "%s in progress (~%dh sim time)." % [str(item["name"]), int(dur)], "info")
	GameState.research_progress_changed.emit(GameState.active_research)
	GameState.state_mutated.emit()
	return true


func cancel_active_research() -> bool:
	if GameState.active_research.is_empty():
		return false
	var ar: Dictionary = GameState.active_research
	var item: Dictionary = get_research_item(str(ar.get("id", "")))
	var refund_cash: float = round(float(ar.get("paid_cash", 0.0)) * EconomyConfig.RESEARCH_CANCEL_CASH_REFUND)
	var refund_rp: float = float(ar.get("paid_rp", 0.0))
	GameState.active_research = {}
	if refund_cash > 0.0:
		GameState.add_cash(refund_cash, false)
	if refund_rp > 0.0:
		GameState.add_research_points(refund_rp)
	AudioManager.play("click")
	GameState.push_notification("Research Cancelled", "Cancelled %s (refunded %s + %d RP)." % [str(item.get("name", "Project")), FormatUtils.money(refund_cash), int(refund_rp)], "info")
	GameState.research_progress_changed.emit({})
	GameState.state_mutated.emit()
	return true


func tick_research_hour(rp_per_day: float = 2.5) -> void:
	if GameState.active_research.is_empty():
		return
	var ar: Dictionary = GameState.active_research
	var rid: String = str(ar.get("id", ""))
	if rid.is_empty() or GameState.has_research(rid):
		GameState.active_research = {}
		GameState.research_progress_changed.emit({})
		return
	# Research Lab output deterministically accelerates active projects (1.0x up to 1.75x)
	var speed_mult: float = clampf(1.0 + maxf(0.0, rp_per_day - 2.5) / 48.0, 1.0, EconomyConfig.RESEARCH_MAX_SPEED_MULT)
	var done: float = float(ar.get("hours_done", 0.0)) + speed_mult
	var req: float = maxf(1.0, float(ar.get("hours_required", 12.0)))
	ar["hours_done"] = minf(req, done)
	GameState.active_research = ar
	if done >= req - 0.001:
		GameState.active_research = {}
		_complete_research(rid)
		GameState.research_progress_changed.emit({})
	else:
		GameState.research_progress_changed.emit(ar)


func _complete_research(research_id: String) -> void:
	if GameState.has_research(research_id):
		return
	var item: Dictionary = get_research_item(research_id)
	if item.is_empty():
		return
	GameState.unlocked_research.append(research_id)
	AudioManager.play("research")
	GameState.push_notification("Research Complete!", "%s: %s" % [item["name"], item["effect_text"]], "success")
	record_progression_event("research", "Researched %s" % str(item["name"]), str(item["effect_text"]))
	GameState.research_unlocked.emit(research_id)
	GameState.state_mutated.emit()


func unlock_research(research_id: String) -> bool:
	var check: Dictionary = can_unlock_research(research_id)
	if not bool(check["ok"]):
		GameState.push_notification("Research Locked", str(check["reason"]), "warning")
		AudioManager.play("error")
		return false
	var item: Dictionary = get_research_item(research_id)
	if not GameState.spend_cash(float(item["cost_cash"]), false):
		return false
	GameState.add_research_points(-float(item["cost_rp"]))
	if not GameState.active_research.is_empty() and str(GameState.active_research.get("id", "")) == research_id:
		GameState.active_research = {}
		GameState.research_progress_changed.emit({})
	_complete_research(research_id)
	return true


# --- Research Modifier Aggregators ---
func _sum_mod(mod_key: String) -> float:
	var total: float = 0.0
	for rid in GameState.unlocked_research:
		var item: Dictionary = get_research_item(rid)
		if not item.is_empty():
			var mods: Dictionary = item.get("mods", {})
			total += float(mods.get(mod_key, 0.0))
	return total


func get_revenue_bonus_global() -> float:
	return _sum_mod("revenue_mult")


func get_cost_reduction() -> float:
	return clampf(_sum_mod("cost_reduction"), 0.0, EconomyConfig.MAX_COST_REDUCTION)


func get_resource_discount() -> float:
	return clampf(_sum_mod("resource_discount"), 0.0, EconomyConfig.MAX_RESOURCE_DISCOUNT)


func get_salary_discount() -> float:
	return clampf(_sum_mod("salary_discount"), 0.0, EconomyConfig.MAX_SALARY_DISCOUNT)


func get_construction_discount() -> float:
	return clampf(_sum_mod("construction_discount"), 0.0, EconomyConfig.MAX_CONSTRUCTION_DISCOUNT)


func get_workforce_cap_bonus() -> int:
	return int(_sum_mod("workforce_cap"))


func get_population_bonus() -> int:
	return int(_sum_mod("pop_bonus"))


func get_staff_productivity_bonus() -> float:
	return _sum_mod("staff_prod")


func get_logistics_research_bonus() -> float:
	return _sum_mod("logistics_bonus")


func get_demand_research_bonus() -> float:
	return _sum_mod("demand_bonus")


func get_automation_floor_research() -> float:
	return _sum_mod("automation_floor")


func get_high_level_bonus() -> float:
	return _sum_mod("high_level_bonus")


func get_loan_rate_reduction() -> float:
	return _sum_mod("loan_rate_reduction")


func get_rp_multiplier() -> float:
	return 1.0 + _sum_mod("rp_mult")


func get_category_research_bonus(category: String) -> float:
	var bonus: float = 0.0
	if category == "Industrial":
		bonus += _sum_mod("industrial_mult")
	elif category == "Retail" or category == "Food":
		bonus += _sum_mod("retail_food_mult")
	elif category == "Financial":
		bonus += _sum_mod("financial_mult")
	# Add Rival Buyout bonuses!
	for rv in GameState.rivals:
		if bool(rv.get("acquired", false)) and str(rv.get("sector", "")) == category:
			bonus += float(rv.get("buyout_bonus", 0.15))
	return bonus


# --- Metric Evaluator (100% Real GameState) ---
func get_metric_value(metric_type: String) -> float:
	match metric_type:
		"buildings_count":
			return float(GameState.buildings.size())
		"employees_count":
			return float(GameState.employees.size())
		"daily_profit":
			return float(GameState.last_economy_snapshot.get("net_profit", 0.0))
		"max_building_level":
			var mx: int = 0
			for pid in GameState.buildings:
				mx = maxi(mx, int(GameState.buildings[pid]["level"]))
			return float(mx)
		"cash":
			return GameState.cash
		"districts_unlocked":
			return float(GameState.unlocked_districts.size())
		"industrial_count":
			return float(GameState.count_buildings_in_category("Industrial"))
		"research_count":
			return float(GameState.unlocked_research.size())
		"lifetime_revenue":
			return GameState.lifetime_revenue
		"has_apex_spire":
			return 1.0 if GameState.is_district_unlocked("apex_spire") else 0.0
		"stage":
			return float(GameState.current_stage)
		"rivals_acquired":
			var cnt: int = 0
			for rv in GameState.rivals:
				if bool(rv.get("acquired", false)):
					cnt += 1
			return float(cnt)
		"employees_trained":
			return float(GameState.total_employees_trained)
		"has_corp_hq":
			return 1.0 if GameState.count_buildings_of_type("corporate_hq") > 0 else 0.0
		"categories_count":
			return float(GameState.count_distinct_categories())
		"profitable_buildings_count":
			return float(GameState.count_profitable_buildings())
		"role_matched_count":
			return float(GameState.count_role_matched_employees())
		"logistics_chain_ready":
			var has_wh: bool = GameState.count_buildings_of_type("warehouse") >= 1
			var rf_cnt: int = GameState.count_buildings_in_category("Retail") + GameState.count_buildings_in_category("Food")
			return 1.0 if (has_wh and rf_cnt >= 2) else 0.0
		_:
			return 0.0


func record_progression_event(kind: String, title: String, detail: String) -> void:
	GameState.progression_history.append({
		"day": GameState.day,
		"kind": kind,
		"title": title,
		"detail": detail,
	})
	if GameState.progression_history.size() > 40:
		GameState.progression_history.pop_front()
	GameState.progression_history_changed.emit()


func get_stage_requirements_status(stage_num: int) -> Array[Dictionary]:
	var st: Dictionary = BusinessCatalog.get_stage_info(stage_num)
	var reqs: Array[Dictionary] = []
	var val: float = GameState.get_total_valuation()
	var min_val: float = float(st.get("min_valuation", 0.0))
	if min_val > 0.0:
		reqs.append({"label": "Empire Valuation", "current": val, "target": min_val, "met": val >= min_val, "is_currency": true})
	var min_b: int = int(st.get("min_businesses", 0))
	if min_b > 0:
		var cur_b: int = GameState.buildings.size()
		reqs.append({"label": "Active Businesses", "current": float(cur_b), "target": float(min_b), "met": cur_b >= min_b, "is_currency": false})
	var min_prof: int = int(st.get("min_profitable", 0))
	if min_prof > 0:
		var cur_p: int = GameState.count_profitable_buildings()
		reqs.append({"label": "Profitable Businesses", "current": float(cur_p), "target": float(min_prof), "met": cur_p >= min_prof, "is_currency": false})
	var min_cat: int = int(st.get("min_categories", 0))
	if min_cat > 1:
		var cur_c: int = GameState.count_distinct_categories()
		reqs.append({"label": "Distinct Sectors", "current": float(cur_c), "target": float(min_cat), "met": cur_c >= min_cat, "is_currency": false})
	var min_dist: int = int(st.get("min_districts", 1))
	if min_dist > 1:
		var cur_d: int = GameState.unlocked_districts.size()
		reqs.append({"label": "Unlocked Districts", "current": float(cur_d), "target": float(min_dist), "met": cur_d >= min_dist, "is_currency": false})
	var min_res: int = int(st.get("min_research", 0))
	if min_res > 0:
		var cur_r: int = GameState.unlocked_research.size()
		reqs.append({"label": "Researched Techs", "current": float(cur_r), "target": float(min_res), "met": cur_r >= min_res, "is_currency": false})
	var min_riv: int = int(st.get("min_rivals_acquired", 0))
	if min_riv > 0:
		var cur_rv: int = int(get_metric_value("rivals_acquired"))
		reqs.append({"label": "Rivals Acquired", "current": float(cur_rv), "target": float(min_riv), "met": cur_rv >= min_riv, "is_currency": false})
	return reqs


func get_available_unlocks() -> Dictionary:
	var unlocked_biz: Array[String] = []
	var next_biz: Array[String] = []
	for def in BusinessCatalog.get_all_definitions():
		if def.unlock_stage <= GameState.current_stage:
			unlocked_biz.append(def.id)
		elif def.unlock_stage == GameState.current_stage + 1:
			next_biz.append(def.display_name)
	var next_districts: Array[String] = []
	for did in BusinessCatalog.DISTRICTS:
		var dinfo: Dictionary = BusinessCatalog.DISTRICTS[did]
		if int(dinfo.get("min_stage", 1)) == GameState.current_stage + 1 and not GameState.is_district_unlocked(did):
			next_districts.append(str(dinfo["name"]))
	return {
		"current_stage": GameState.current_stage,
		"unlocked_business_count": unlocked_biz.size(),
		"next_stage_businesses": next_biz,
		"next_stage_districts": next_districts,
	}


func get_progression_summary() -> Dictionary:
	var unclaimed: int = 0
	for oid in GameState.completed_objectives:
		if not GameState.claimed_objectives.has(oid):
			unclaimed += 1
	var next_stage: int = mini(6, GameState.current_stage + 1)
	var reqs: Array[Dictionary] = get_stage_requirements_status(next_stage) if GameState.current_stage < 6 else []
	var met_count: int = 0
	for r in reqs:
		if bool(r["met"]):
			met_count += 1
	return {
		"stage": GameState.current_stage,
		"stage_info": BusinessCatalog.get_stage_info(GameState.current_stage),
		"next_stage_reqs": reqs,
		"next_stage_met": met_count,
		"next_stage_total": reqs.size(),
		"unclaimed_objectives": unclaimed,
		"completed_objectives": GameState.completed_objectives.size(),
		"total_objectives": objectives_catalog.size(),
		"unlocked_achievements": GameState.unlocked_achievements.size(),
		"total_achievements": achievements_catalog.size(),
		"history_count": GameState.progression_history.size(),
	}


func evaluate_all() -> void:
	_evaluate_stage()
	_evaluate_objectives()
	_evaluate_achievements()


func _evaluate_stage() -> void:
	var target_stage: int = GameState.current_stage
	for st in BusinessCatalog.STAGES:
		var s_num: int = int(st["stage"])
		if s_num <= target_stage:
			continue
		var reqs: Array[Dictionary] = get_stage_requirements_status(s_num)
		var all_met: bool = true
		for r in reqs:
			if not bool(r["met"]):
				all_met = false
				break
		if all_met:
			target_stage = s_num
	if target_stage > GameState.current_stage:
		GameState.current_stage = target_stage
		var info: Dictionary = BusinessCatalog.get_stage_info(target_stage)
		AudioManager.play("achievement")
		GameState.push_notification(
			"STAGE %d REACHED: %s!" % [target_stage, info["title"]],
			"Unlocked: %s" % info["unlock_summary"],
			"achievement"
		)
		record_progression_event("stage", "Stage %d: %s" % [target_stage, str(info["title"])], str(info["unlock_summary"]))
		GameState.stage_changed.emit(target_stage, info)


func _evaluate_objectives() -> void:
	var changed: bool = false
	for obj in objectives_catalog:
		var oid: String = str(obj["id"])
		if GameState.completed_objectives.has(oid):
			continue
		var cur: float = get_metric_value(str(obj["type"]))
		if cur >= float(obj["target"]):
			GameState.completed_objectives.append(oid)
			changed = true
			AudioManager.play("notify")
			GameState.push_notification(
				"Objective Complete!",
				"%s — claim %s + %d RP in Objectives." % [obj["title"], FormatUtils.money(float(obj["reward_cash"])), int(obj["reward_rp"])],
				"success"
			)
	if changed:
		GameState.objective_updated.emit()


func claim_objective(objective_id: String) -> bool:
	if not GameState.completed_objectives.has(objective_id):
		return false
	if GameState.claimed_objectives.has(objective_id):
		return false
	for obj in objectives_catalog:
		if str(obj["id"]) == objective_id:
			GameState.claimed_objectives.append(objective_id)
			GameState.add_cash(float(obj["reward_cash"]), false)
			GameState.add_research_points(float(obj["reward_rp"]))
			AudioManager.play("cash")
			GameState.objective_updated.emit()
			evaluate_all()
			return true
	return false


func _evaluate_achievements() -> void:
	for ach in achievements_catalog:
		var aid: String = str(ach["id"])
		if GameState.unlocked_achievements.has(aid):
			continue
		if get_metric_value(str(ach["check"])) >= float(ach["target"]):
			GameState.unlocked_achievements.append(aid)
			AudioManager.play("achievement")
			GameState.push_notification("Achievement Unlocked!", "%s — %s" % [ach["title"], ach["desc"]], "achievement")
			GameState.achievement_unlocked.emit(ach)


# --- Daily Events, Rivals, and Special Contracts ---
func on_new_day(day_num: int, daily_summary: Dictionary) -> void:
	# 1. Tick active market event
	if not GameState.active_event.is_empty():
		var rem: int = int(GameState.active_event.get("remaining_days", 0)) - 1
		if rem <= 0:
			var ended_title: String = str(GameState.active_event.get("title", "Event"))
			GameState.active_event = {}
			GameState.push_notification("Market Normalized", "%s has concluded." % ended_title, "info")
			GameState.market_event_changed.emit({})
		else:
			GameState.active_event["remaining_days"] = rem
			GameState.market_event_changed.emit(GameState.active_event)
	elif day_num >= 4 and (day_num % 6 == 0 or randf() < 0.22):
		var picked: Dictionary = MARKET_EVENTS[randi() % MARKET_EVENTS.size()].duplicate(true)
		picked["remaining_days"] = int(picked["duration_days"])
		GameState.active_event = picked
		AudioManager.play("notify")
		GameState.push_notification("Market Event: %s" % picked["title"], picked["desc"], str(picked.get("kind", "info")))
		GameState.market_event_changed.emit(GameState.active_event)

	# 2. Grow AI Rival Corporations deterministically with smooth logistic tapering (never unreachable)
	for i in range(GameState.rivals.size()):
		var rv: Dictionary = GameState.rivals[i]
		if not bool(rv.get("acquired", false)):
			var cur_val: float = float(rv["valuation"])
			var base_val: float = float(rv.get("base_valuation", cur_val))
			var cap_val: float = base_val * EconomyConfig.RIVAL_MAX_VALUATION_MULT
			var headroom: float = clampf(1.0 - (cur_val / maxf(1.0, cap_val)), 0.0, 1.0)
			# Deterministic cyclical expansion factor (no unseeded RNG drift!)
			var cycle_wave: float = 0.96 + 0.14 * sin(float(day_num) * 0.65 + float(i) * 1.7)
			var gr: float = float(rv.get("growth_rate", 0.025)) * headroom * cycle_wave
			var new_val: float = round(minf(cap_val, cur_val * (1.0 + gr)) / 100.0) * 100.0
			rv["valuation"] = new_val
			# Log deterministic milestone developments every 7 days for active rivals
			if day_num > 1 and (day_num + i * 2) % 7 == 0 and new_val > cur_val + 100.0:
				var headline: String = "Day %d: %s (%s) expanded valuation to %s." % [day_num, str(rv["name"]), str(rv.get("strategy", rv["sector"])), FormatUtils.money(new_val)]
				GameState.rival_feed.append(headline)
				if GameState.rival_feed.size() > 12:
					GameState.rival_feed.pop_front()
	GameState.rivals_updated.emit()

	# 3. Tick & Spawn Special Business Contracts
	_tick_contracts(day_num, daily_summary)

	# 4. Refresh candidate pool every 3 days
	if day_num % 3 == 0:
		GameState.refresh_candidates(true)

	evaluate_all()


func _tick_contracts(day_num: int, daily_summary: Dictionary) -> void:
	var day_rev: float = float(daily_summary.get("revenue", 0.0))
	var updated: Array[Dictionary] = []
	for c in GameState.active_contracts:
		if bool(c.get("accepted", false)):
			c["progress"] = float(c.get("progress", 0.0)) + day_rev
			c["days_left"] = int(c.get("days_left", 1)) - 1
			if float(c["progress"]) >= float(c["target_revenue"]):
				var reward: float = float(c["reward_cash"])
				GameState.add_cash(reward, true)
				GameState.add_research_points(float(c.get("reward_rp", 15.0)))
				AudioManager.play("achievement")
				GameState.push_notification("Contract Fulfilled!", "%s paid out %s!" % [c["title"], FormatUtils.money(reward)], "success")
				continue
			elif int(c["days_left"]) <= 0:
				GameState.push_notification("Contract Expired", "%s missed its deadline." % c["title"], "warning")
				continue
		else:
			c["days_left"] = int(c.get("days_left", 1)) - 1
			if int(c["days_left"]) <= 0:
				continue
		updated.append(c)

	# Offer a fresh contract if fewer than 2 exist and player owns at least 1 business
	if updated.size() < 2 and GameState.buildings.size() >= 1 and (day_num % 3 == 0 or updated.is_empty()):
		var est_rev: float = maxf(1800.0, float(GameState.last_economy_snapshot.get("revenue", 2000.0)))
		var target_rev: float = round((est_rev * 3.2) / 500.0) * 500.0
		var reward_cash: float = round((target_rev * 0.42) / 100.0) * 100.0
		var titles: Array[String] = [
			"Metro Supply Surge", "Corporate Catering Deal", "Civic Growth Initiative",
			"VIP Hospitality Charter", "Neon Expo Partnership", "Smart City Pilot",
		]
		updated.append({
			"id": "contract_%d_%d" % [day_num, randi() % 999],
			"title": titles[randi() % titles.size()],
			"target_revenue": target_rev,
			"progress": 0.0,
			"days_left": 4,
			"reward_cash": reward_cash,
			"reward_rp": float(10 + GameState.current_stage * 8),
			"accepted": false,
		})
	GameState.active_contracts = updated
	GameState.contracts_updated.emit()


func accept_contract(contract_id: String) -> bool:
	for c in GameState.active_contracts:
		if str(c["id"]) == contract_id and not bool(c["accepted"]):
			c["accepted"] = true
			c["days_left"] = 4
			AudioManager.play("click")
			GameState.push_notification("Contract Accepted", "Generate %s revenue in 4 days to earn %s." % [FormatUtils.money(float(c["target_revenue"])), FormatUtils.money(float(c["reward_cash"]))], "info")
			GameState.contracts_updated.emit()
			return true
	return false


func buyout_rival(rival_id: String) -> bool:
	for rv in GameState.rivals:
		if str(rv["id"]) == rival_id:
			if bool(rv.get("acquired", false)):
				return false
			var cost: float = float(rv["valuation"]) * EconomyConfig.RIVAL_BUYOUT_MULT
			if not GameState.spend_cash(cost, false):
				GameState.push_notification("Insufficient Funds", "Acquisition requires %s." % FormatUtils.money(cost), "warning")
				AudioManager.play("error")
				return false
			rv["acquired"] = true
			rv["active_pressure"] = 0.0
			rv["player_share"] = 1.0
			AudioManager.play("achievement")
			GameState.push_notification(
				"CORPORATE ACQUISITION!",
				"Acquired %s! Permanent +%d%% %s revenue!" % [rv["name"], int(float(rv["buyout_bonus"]) * 100.0), rv["sector"]],
				"achievement"
			)
			var headline: String = "Day %d: Acquired %s for %s (+%d%% %s yield)." % [GameState.day, str(rv["name"]), FormatUtils.money(cost), int(float(rv["buyout_bonus"]) * 100.0), str(rv["sector"])]
			GameState.rival_feed.append(headline)
			if GameState.rival_feed.size() > 12:
				GameState.rival_feed.pop_front()
			record_progression_event("acquisition", "Acquired %s" % str(rv["name"]), "+%d%% permanent %s sector revenue" % [int(float(rv["buyout_bonus"]) * 100.0), str(rv["sector"])])
			GameState.rivals_updated.emit()
			GameState.state_mutated.emit()
			return true
	return false
