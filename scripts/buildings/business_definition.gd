class_name BusinessDefinition
extends Resource

## Data-driven configuration resource describing a buildable business type.

@export var id: String = ""
@export var display_name: String = ""
@export var category: String = "Retail"
@export var description: String = ""
@export var synergy_hint: String = ""

@export var construction_cost: float = 5000.0
@export var base_revenue: float = 1500.0
@export var base_maintenance: float = 350.0
@export var base_resource_cost: float = 200.0
@export var employees_required: int = 2
@export var production_capacity: float = 100.0
@export var max_level: int = 5

@export var unlock_stage: int = 1
@export var required_research: String = ""
@export var preferred_district: String = ""

## Interconnected city bonuses per level
@export var research_points_per_day: float = 0.0
@export var population_bonus: int = 0
@export var workforce_bonus: int = 0
@export var supply_output: float = 0.0
@export var logistics_bonus: float = 0.0
@export var automation_bonus: float = 0.0
@export var finance_bonus: float = 0.0

## Visual styling for procedural low-poly 3D buildings
@export var primary_color: Color = Color(0.18, 0.24, 0.34)
@export var accent_color: Color = Color(0.28, 0.42, 0.56)
@export var neon_color: Color = Color(0.0, 0.9, 1.0)
@export var arch_style: String = "retail"


func get_upgrade_cost(current_level: int) -> float:
	# Predictable escalating upgrade cost: ~0.95x, 1.8x, 3.2x, 5.5x of construction cost
	var mult: float = 0.95 * pow(1.82, float(current_level - 1))
	return round(construction_cost * mult / 100.0) * 100.0


func get_level_revenue_mult(level: int) -> float:
	# Lv1=1.0, Lv2=1.75, Lv3=2.75, Lv4=4.10, Lv5=6.00
	match level:
		1:
			return 1.0
		2:
			return 1.75
		3:
			return 2.75
		4:
			return 4.10
		5:
			return 6.00
		_:
			return 1.0 + float(level - 1) * 1.15


func get_level_maint_mult(level: int) -> float:
	# Maintenance grows slower than revenue so upgrading genuinely boosts margins
	return 1.0 + float(level - 1) * 0.55


func get_required_employees(level: int) -> int:
	if employees_required <= 0:
		return 0
	return employees_required + int(floor(float(level - 1) * maxf(1.0, float(employees_required) * 0.45)))


func get_valuation(level: int) -> float:
	var total: float = construction_cost
	for lv in range(1, level):
		total += get_upgrade_cost(lv)
	return total * 1.15
