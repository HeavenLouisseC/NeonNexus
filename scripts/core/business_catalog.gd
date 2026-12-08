extends Node

## Central data-driven catalog for BusinessDefinitions, Districts, and Progression Stages.
## Automatically loads built-in definitions AND any custom .tres files in res://resources/businesses/.

const CATEGORIES: Array[String] = [
	"Retail",
	"Food",
	"Industrial",
	"Entertainment",
	"Technology",
	"Financial",
	"Civic",
]

const CATEGORY_COLORS: Dictionary = {
	"Retail": Color(0.0, 0.85, 0.95),
	"Food": Color(1.0, 0.55, 0.22),
	"Industrial": Color(0.95, 0.78, 0.18),
	"Entertainment": Color(0.92, 0.28, 0.88),
	"Technology": Color(0.25, 0.62, 1.0),
	"Financial": Color(0.98, 0.82, 0.25),
	"Civic": Color(0.22, 0.92, 0.56),
}

const DISTRICTS: Dictionary = {
	"neon_quarter": {
		"id": "neon_quarter",
		"name": "Neon Quarter",
		"subtitle": "Starter Mixed District",
		"min_stage": 1,
		"unlock_cost": 0.0,
		"plot_base_cost": 2500.0,
		"bonus_category": "Retail",
		"bonus_pct": 0.10,
		"color": Color(0.0, 0.88, 0.96),
		"description": "Vibrant downtown hub with +10% Retail & Civic performance.",
	},
	"harbor_industrial": {
		"id": "harbor_industrial",
		"name": "Harbor Industrial",
		"subtitle": "Supply Chain & Logistics Zone",
		"min_stage": 2,
		"unlock_cost": 25000.0,
		"plot_base_cost": 6500.0,
		"bonus_category": "Industrial",
		"bonus_pct": 0.20,
		"color": Color(0.96, 0.72, 0.16),
		"description": "Heavy freight docks granting +20% Industrial output & revenue.",
	},
	"midtown_commerce": {
		"id": "midtown_commerce",
		"name": "Midtown Plaza",
		"subtitle": "Luxury Hospitality & Nightlife",
		"min_stage": 3,
		"unlock_cost": 110000.0,
		"plot_base_cost": 16000.0,
		"bonus_category": "Entertainment",
		"bonus_pct": 0.20,
		"color": Color(0.94, 0.28, 0.84),
		"description": "Bustling neon avenues with +20% Food & Entertainment demand.",
	},
	"apex_spire": {
		"id": "apex_spire",
		"name": "Apex Tech Spire",
		"subtitle": "Corporate & Innovation Core",
		"min_stage": 4,
		"unlock_cost": 450000.0,
		"plot_base_cost": 45000.0,
		"bonus_category": "Technology",
		"bonus_pct": 0.25,
		"color": Color(0.28, 0.65, 1.0),
		"description": "Elite glass skyscraper district granting +25% Tech & Financial yield.",
	},
}

const STAGES: Array[Dictionary] = [
	{
		"stage": 1,
		"title": "Startup Entrepreneur",
		"min_valuation": 0.0,
		"min_businesses": 0,
		"min_profitable": 0,
		"min_categories": 0,
		"min_districts": 1,
		"min_research": 0,
		"min_rivals_acquired": 0,
		"color": Color(0.45, 0.85, 0.98),
		"unlock_summary": "Convenience Store, Coffee Shop, Neon Residence",
	},
	{
		"stage": 2,
		"title": "Local Business Owner",
		"min_valuation": 35000.0,
		"min_businesses": 2,
		"min_profitable": 1,
		"min_categories": 1,
		"min_districts": 1,
		"min_research": 0,
		"min_rivals_acquired": 0,
		"color": Color(0.24, 0.92, 0.60),
		"unlock_summary": "Supermarket, Bistro, Fast Food, Hydro Farm, Arcade & Harbor Industrial",
	},
	{
		"stage": 3,
		"title": "Established Operator",
		"min_valuation": 180000.0,
		"min_businesses": 5,
		"min_profitable": 3,
		"min_categories": 2,
		"min_districts": 2,
		"min_research": 0,
		"min_rivals_acquired": 0,
		"color": Color(0.98, 0.78, 0.22),
		"unlock_summary": "Electronics, Factories, Warehouse, Cinema, Research Lab & Midtown Plaza",
	},
	{
		"stage": 4,
		"title": "Regional Entrepreneur",
		"min_valuation": 950000.0,
		"min_businesses": 9,
		"min_profitable": 6,
		"min_categories": 3,
		"min_districts": 2,
		"min_research": 2,
		"min_rivals_acquired": 0,
		"color": Color(0.95, 0.38, 0.88),
		"unlock_summary": "Mall, Grand Hotel, Complex, Software, Robotics, Bank & Apex Tech Spire",
	},
	{
		"stage": 5,
		"title": "Business Magnate",
		"min_valuation": 6000000.0,
		"min_businesses": 14,
		"min_profitable": 10,
		"min_categories": 4,
		"min_districts": 3,
		"min_research": 5,
		"min_rivals_acquired": 0,
		"color": Color(1.0, 0.84, 0.20),
		"unlock_summary": "Tech HQ, Investment Firm, Billionaire Corporate HQ",
	},
	{
		"stage": 6,
		"title": "Economic Legend",
		"min_valuation": 50000000.0,
		"min_businesses": 20,
		"min_profitable": 15,
		"min_categories": 5,
		"min_districts": 4,
		"min_research": 8,
		"min_rivals_acquired": 1,
		"color": Color(0.55, 0.95, 1.0),
		"unlock_summary": "Supreme Empire Prestige (+18% Citywide Demand)",
	},
]

var _definitions: Dictionary = {}
var _ordered_ids: Array[String] = []


func _ready() -> void:
	_register_default_businesses()
	_load_custom_business_resources()


func _register(def: BusinessDefinition) -> void:
	_definitions[def.id] = def
	if not _ordered_ids.has(def.id):
		_ordered_ids.append(def.id)


func _make_def(cfg: Dictionary) -> BusinessDefinition:
	var d := BusinessDefinition.new()
	d.id = cfg.get("id", "")
	d.display_name = cfg.get("name", "")
	d.category = cfg.get("category", "Retail")
	d.description = cfg.get("desc", "")
	d.synergy_hint = cfg.get("synergy", "")
	d.construction_cost = float(cfg.get("cost", 5000.0))
	d.base_revenue = float(cfg.get("rev", 1500.0))
	d.base_maintenance = float(cfg.get("maint", 300.0))
	d.base_resource_cost = float(cfg.get("res_cost", 150.0))
	d.employees_required = int(cfg.get("emp", 2))
	d.production_capacity = float(cfg.get("cap", 100.0))
	d.unlock_stage = int(cfg.get("stage", 1))
	d.required_research = str(cfg.get("research", ""))
	d.preferred_district = str(cfg.get("district", ""))
	d.max_instances = int(cfg.get("max_inst", 0))
	d.research_points_per_day = float(cfg.get("rp", 0.0))
	d.population_bonus = int(cfg.get("pop", 0))
	d.workforce_bonus = int(cfg.get("workforce", 0))
	d.supply_output = float(cfg.get("supply", 0.0))
	d.logistics_bonus = float(cfg.get("logistics", 0.0))
	d.automation_bonus = float(cfg.get("automation", 0.0))
	d.finance_bonus = float(cfg.get("finance", 0.0))
	d.primary_color = cfg.get("primary", Color(0.18, 0.24, 0.34))
	d.accent_color = cfg.get("accent", Color(0.28, 0.42, 0.56))
	d.neon_color = cfg.get("neon", CATEGORY_COLORS.get(d.category, Color.CYAN))
	d.arch_style = str(cfg.get("style", d.category.to_lower()))
	return d


func _register_default_businesses() -> void:
	var list: Array[Dictionary] = [
		# --- A. RETAIL ---
		{
			"id": "convenience_store",
			"name": "Convenience Store",
			"category": "Retail",
			"desc": "24/7 neon corner mart serving everyday urban essentials.",
			"synergy": "Benefits from Warehouses & Residential population.",
			"cost": 4000.0, "rev": 1250.0, "maint": 260.0, "res_cost": 220.0, "emp": 2, "cap": 100.0,
			"stage": 1, "district": "neon_quarter",
			"primary": Color(0.16, 0.23, 0.34), "accent": Color(0.22, 0.42, 0.55), "neon": Color(0.0, 0.92, 1.0),
			"style": "retail",
		},
		{
			"id": "supermarket",
			"name": "Supermarket",
			"category": "Retail",
			"desc": "High-volume grocery & household goods market.",
			"synergy": "Boosted by Hydroponic Farms & Food Factories.",
			"cost": 16000.0, "rev": 3700.0, "maint": 800.0, "res_cost": 680.0, "emp": 5, "cap": 320.0,
			"stage": 2, "district": "neon_quarter",
			"primary": Color(0.14, 0.26, 0.34), "accent": Color(0.18, 0.52, 0.58), "neon": Color(0.15, 0.95, 0.82),
			"style": "retail",
		},
		{
			"id": "electronics_store",
			"name": "Electronics Store",
			"category": "Retail",
			"desc": "Cyber-gadgets, holo-displays, and smart home hardware.",
			"synergy": "Boosted by Manufacturing Plants & Software Studios.",
			"cost": 42000.0, "rev": 8800.0, "maint": 1950.0, "res_cost": 1700.0, "emp": 7, "cap": 450.0,
			"stage": 3, "district": "neon_quarter",
			"primary": Color(0.14, 0.20, 0.36), "accent": Color(0.24, 0.38, 0.68), "neon": Color(0.22, 0.78, 1.0),
			"style": "retail",
		},
		{
			"id": "shopping_mall",
			"name": "Shopping Mall",
			"category": "Retail",
			"desc": "Multi-level retail atrium drawing crowds from across the city.",
			"synergy": "Massive revenue multiplier with strong Logistics & Population.",
			"cost": 155000.0, "rev": 29500.0, "maint": 6600.0, "res_cost": 5400.0, "emp": 14, "cap": 1400.0,
			"stage": 4, "district": "midtown_commerce",
			"primary": Color(0.18, 0.24, 0.38), "accent": Color(0.32, 0.55, 0.72), "neon": Color(0.0, 0.96, 0.92),
			"style": "retail_mall",
		},
		# --- B. FOOD & HOSPITALITY ---
		{
			"id": "coffee_shop",
			"name": "Coffee Shop",
			"category": "Food",
			"desc": "Artisanal espresso lounge fueling downtown commuters.",
			"synergy": "High margins; thrives near offices and residences.",
			"cost": 5500.0, "rev": 1600.0, "maint": 340.0, "res_cost": 280.0, "emp": 2, "cap": 120.0,
			"stage": 1, "district": "neon_quarter",
			"primary": Color(0.28, 0.20, 0.18), "accent": Color(0.54, 0.34, 0.24), "neon": Color(1.0, 0.62, 0.24),
			"style": "food",
		},
		{
			"id": "restaurant",
			"name": "Bistro Restaurant",
			"category": "Food",
			"desc": "Upscale culinary dining with curated neon terrace seating.",
			"synergy": "Lower ingredient costs when paired with Hydroponic Farms.",
			"cost": 14500.0, "rev": 3500.0, "maint": 760.0, "res_cost": 640.0, "emp": 4, "cap": 240.0,
			"stage": 2, "district": "midtown_commerce",
			"primary": Color(0.30, 0.18, 0.20), "accent": Color(0.62, 0.28, 0.30), "neon": Color(1.0, 0.44, 0.28),
			"style": "food",
		},
		{
			"id": "fast_food_chain",
			"name": "Fast Food Hub",
			"category": "Food",
			"desc": "Automated drive-thru dining engineered for peak throughput.",
			"synergy": "Huge throughput bonus from Food Processing Plants.",
			"cost": 29000.0, "rev": 6500.0, "maint": 1400.0, "res_cost": 1200.0, "emp": 6, "cap": 520.0,
			"stage": 2, "district": "midtown_commerce",
			"primary": Color(0.34, 0.18, 0.14), "accent": Color(0.75, 0.38, 0.16), "neon": Color(1.0, 0.75, 0.18),
			"style": "food",
		},
		{
			"id": "hotel",
			"name": "Neon Grand Hotel",
			"category": "Food",
			"desc": "Luxury skyline hospitality tower attracting VIP tourists.",
			"synergy": "+250 City Population demand & strong Entertainment synergy.",
			"cost": 135000.0, "rev": 26000.0, "maint": 5800.0, "res_cost": 3600.0, "emp": 12, "cap": 900.0,
			"stage": 4, "district": "midtown_commerce", "pop": 250,
			"primary": Color(0.24, 0.18, 0.30), "accent": Color(0.58, 0.32, 0.48), "neon": Color(1.0, 0.48, 0.62),
			"style": "hotel",
		},
		# --- C. INDUSTRIAL & SUPPLY CHAIN ---
		{
			"id": "farm",
			"name": "Hydroponic Farm",
			"category": "Industrial",
			"desc": "Vertical LED greenhouses supplying fresh produce citywide.",
			"synergy": "+35 Supply Chain Output — lowers Food/Retail costs & boosts efficiency.",
			"cost": 12000.0, "rev": 2600.0, "maint": 560.0, "res_cost": 260.0, "emp": 3, "cap": 300.0,
			"stage": 2, "district": "harbor_industrial", "supply": 35.0,
			"primary": Color(0.16, 0.28, 0.22), "accent": Color(0.28, 0.56, 0.36), "neon": Color(0.40, 0.96, 0.48),
			"style": "industrial_farm",
		},
		{
			"id": "food_factory",
			"name": "Food Processing Plant",
			"category": "Industrial",
			"desc": "Industrial packaging and distribution of gourmet food supplies.",
			"synergy": "+75 Supply Chain Output — powers Restaurants & Supermarkets.",
			"cost": 36000.0, "rev": 7200.0, "maint": 1650.0, "res_cost": 1050.0, "emp": 6, "cap": 650.0,
			"stage": 3, "district": "harbor_industrial", "supply": 75.0,
			"primary": Color(0.26, 0.25, 0.20), "accent": Color(0.60, 0.48, 0.22), "neon": Color(0.98, 0.78, 0.22),
			"style": "industrial",
		},
		{
			"id": "manufacturing_plant",
			"name": "Manufacturing Plant",
			"category": "Industrial",
			"desc": "Precision fabrication lines producing high-margin consumer goods.",
			"synergy": "+110 Supply Chain Output — drives Electronics & Malls.",
			"cost": 62000.0, "rev": 12400.0, "maint": 2850.0, "res_cost": 1950.0, "emp": 9, "cap": 950.0,
			"stage": 3, "district": "harbor_industrial", "supply": 110.0,
			"primary": Color(0.24, 0.24, 0.28), "accent": Color(0.55, 0.44, 0.22), "neon": Color(1.0, 0.65, 0.15),
			"style": "industrial",
		},
		{
			"id": "warehouse",
			"name": "Logistics Warehouse",
			"category": "Industrial",
			"desc": "Smart drone-assisted fulfillment hub streamlining distribution.",
			"synergy": "+10% Citywide Distribution Efficiency per level (stacks!).",
			"cost": 26000.0, "rev": 4800.0, "maint": 1100.0, "res_cost": 420.0, "emp": 4, "cap": 800.0,
			"stage": 3, "district": "harbor_industrial", "supply": 45.0, "logistics": 0.10,
			"primary": Color(0.20, 0.24, 0.30), "accent": Color(0.42, 0.50, 0.58), "neon": Color(0.98, 0.84, 0.30),
			"style": "warehouse",
		},
		# --- D. ENTERTAINMENT ---
		{
			"id": "arcade",
			"name": "Cyber Arcade",
			"category": "Entertainment",
			"desc": "VR arenas and retro-futuristic neon gaming lounge.",
			"synergy": "Boosts citywide customer excitement and foot traffic.",
			"cost": 20000.0, "rev": 4500.0, "maint": 960.0, "res_cost": 550.0, "emp": 4, "cap": 300.0,
			"stage": 2, "district": "midtown_commerce", "pop": 60,
			"primary": Color(0.22, 0.14, 0.32), "accent": Color(0.54, 0.20, 0.66), "neon": Color(0.96, 0.25, 0.92),
			"style": "entertainment",
		},
		{
			"id": "cinema",
			"name": "Holo Cinema",
			"category": "Entertainment",
			"desc": "360-degree immersive holographic theater multiplex.",
			"synergy": "+120 City Demand Population & strong weekend surge revenue.",
			"cost": 52000.0, "rev": 10500.0, "maint": 2350.0, "res_cost": 1350.0, "emp": 7, "cap": 600.0,
			"stage": 3, "district": "midtown_commerce", "pop": 120,
			"primary": Color(0.24, 0.14, 0.34), "accent": Color(0.62, 0.22, 0.58), "neon": Color(0.98, 0.28, 0.72),
			"style": "entertainment",
		},
		{
			"id": "entertainment_complex",
			"name": "Entertainment Complex",
			"category": "Entertainment",
			"desc": "Iconic neon dome hosting concerts, esports, and luxury dining.",
			"synergy": "+350 City Demand Population — elevates nearby Hospitality & Retail.",
			"cost": 210000.0, "rev": 39500.0, "maint": 8800.0, "res_cost": 5600.0, "emp": 15, "cap": 1800.0,
			"stage": 4, "district": "midtown_commerce", "pop": 350,
			"primary": Color(0.20, 0.12, 0.34), "accent": Color(0.64, 0.18, 0.74), "neon": Color(0.95, 0.32, 1.0),
			"style": "entertainment_dome",
		},
		# --- E. TECHNOLOGY ---
		{
			"id": "research_lab",
			"name": "Research Laboratory",
			"category": "Technology",
			"desc": "Applied R&D center producing Research Points for empire upgrades.",
			"synergy": "+12 Research Points/day per level to unlock technology tree!",
			"cost": 48000.0, "rev": 8200.0, "maint": 2200.0, "res_cost": 950.0, "emp": 6, "cap": 300.0,
			"stage": 3, "district": "apex_spire", "rp": 12.0,
			"primary": Color(0.14, 0.22, 0.36), "accent": Color(0.24, 0.48, 0.78), "neon": Color(0.24, 0.78, 1.0),
			"style": "tech",
		},
		{
			"id": "software_company",
			"name": "Software Studio",
			"category": "Technology",
			"desc": "Cloud AI & enterprise SaaS powerhouse with recurring margins.",
			"synergy": "+8 Research Points/day & ultra-low resource overhead.",
			"cost": 92000.0, "rev": 18500.0, "maint": 4100.0, "res_cost": 1250.0, "emp": 9, "cap": 700.0,
			"stage": 4, "district": "apex_spire", "rp": 8.0,
			"primary": Color(0.12, 0.20, 0.36), "accent": Color(0.22, 0.46, 0.85), "neon": Color(0.32, 0.65, 1.0),
			"style": "tech",
		},
		{
			"id": "robotics_factory",
			"name": "Robotics Factory",
			"category": "Technology",
			"desc": "Autonomous assembly campus building commercial workforce drones.",
			"synergy": "+8% Citywide Automation Floor per level + 10 RP/day + 90 Supply.",
			"cost": 265000.0, "rev": 48000.0, "maint": 11200.0, "res_cost": 7200.0, "emp": 11, "cap": 1400.0,
			"stage": 4, "district": "apex_spire", "rp": 10.0, "supply": 90.0, "automation": 0.06,
			"primary": Color(0.16, 0.22, 0.34), "accent": Color(0.28, 0.56, 0.82), "neon": Color(0.10, 0.90, 1.0),
			"style": "tech_tower",
		},
		{
			"id": "tech_hq",
			"name": "Technology HQ",
			"category": "Technology",
			"desc": "Flagship glass innovation campus defining the global digital economy.",
			"synergy": "+30 Research Points/day & +10% Empire Tech synergy.",
			"cost": 820000.0, "rev": 138000.0, "maint": 32000.0, "res_cost": 18000.0, "emp": 18, "cap": 3500.0,
			"stage": 5, "district": "apex_spire", "max_inst": 2, "rp": 30.0, "automation": 0.05,
			"primary": Color(0.10, 0.18, 0.34), "accent": Color(0.20, 0.54, 0.95), "neon": Color(0.30, 0.88, 1.0),
			"style": "tech_hq",
		},
		# --- F. FINANCIAL ---
		{
			"id": "bank",
			"name": "Nexus Bank",
			"category": "Financial",
			"desc": "Commercial credit institution profiting from city growth & reserves.",
			"synergy": "+6% Citywide Revenue Multiplier & lowers loan interest rate!",
			"cost": 290000.0, "rev": 52000.0, "maint": 12500.0, "res_cost": 3000.0, "emp": 10, "cap": 1600.0,
			"stage": 4, "district": "apex_spire", "finance": 0.05,
			"primary": Color(0.14, 0.16, 0.24), "accent": Color(0.68, 0.56, 0.22), "neon": Color(1.0, 0.84, 0.24),
			"style": "financial",
		},
		{
			"id": "investment_firm",
			"name": "Investment Firm",
			"category": "Financial",
			"desc": "Algorithmic capital markets desk multiplying corporate equity.",
			"synergy": "+12% Empire Revenue & Valuation synergy per firm.",
			"cost": 740000.0, "rev": 125000.0, "maint": 28000.0, "res_cost": 7500.0, "emp": 14, "cap": 3200.0,
			"stage": 5, "district": "apex_spire", "max_inst": 3, "finance": 0.09,
			"primary": Color(0.12, 0.14, 0.22), "accent": Color(0.78, 0.64, 0.20), "neon": Color(1.0, 0.88, 0.32),
			"style": "financial",
		},
		{
			"id": "corporate_hq",
			"name": "Corporate HQ",
			"category": "Financial",
			"desc": "Monumental billionaire landmark tower commanding global markets.",
			"synergy": "+25% Empire-wide Revenue Multiplier, +18 RP/day, Monument Prestige!",
			"cost": 2400000.0, "rev": 385000.0, "maint": 88000.0, "res_cost": 28000.0, "emp": 22, "cap": 8000.0,
			"stage": 5, "district": "apex_spire", "max_inst": 2, "rp": 18.0, "finance": 0.18, "pop": 500,
			"primary": Color(0.10, 0.12, 0.20), "accent": Color(0.88, 0.72, 0.22), "neon": Color(1.0, 0.86, 0.26),
			"style": "corporate_hq",
		},
		# --- G. CIVIC / WORKFORCE SYNERGY ---
		{
			"id": "residential_tower",
			"name": "Neon Residence",
			"category": "Civic",
			"desc": "Modern modular apartments expanding your city's customers & workforce.",
			"synergy": "+180 Population & +8 Workforce Capacity per level + steady rent.",
			"cost": 9000.0, "rev": 1550.0, "maint": 320.0, "res_cost": 80.0, "emp": 1, "cap": 150.0,
			"stage": 1, "district": "neon_quarter", "pop": 180, "workforce": 8,
			"primary": Color(0.16, 0.26, 0.28), "accent": Color(0.24, 0.52, 0.46), "neon": Color(0.22, 0.96, 0.64),
			"style": "residential",
		},
	]

	for cfg in list:
		_register(_make_def(cfg))


func _load_custom_business_resources() -> void:
	var dir := DirAccess.open("res://resources/businesses")
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and (fname.ends_with(".tres") or fname.ends_with(".res")):
			var loaded := load("res://resources/businesses/" + fname)
			if loaded is BusinessDefinition and not loaded.id.is_empty():
				_register(loaded)
		fname = dir.get_next()
	dir.list_dir_end()


func get_definition(business_id: String) -> BusinessDefinition:
	return _definitions.get(business_id, null)


func get_all_definitions() -> Array[BusinessDefinition]:
	var result: Array[BusinessDefinition] = []
	for id in _ordered_ids:
		result.append(_definitions[id])
	return result


func get_by_category(category: String) -> Array[BusinessDefinition]:
	if category == "All" or category.is_empty():
		return get_all_definitions()
	var result: Array[BusinessDefinition] = []
	for id in _ordered_ids:
		var def: BusinessDefinition = _definitions[id]
		if def.category == category:
			result.append(def)
	return result


func get_district(district_id: String) -> Dictionary:
	return DISTRICTS.get(district_id, {})


func get_stage_info(stage_num: int) -> Dictionary:
	var idx: int = clampi(stage_num - 1, 0, STAGES.size() - 1)
	return STAGES[idx]
