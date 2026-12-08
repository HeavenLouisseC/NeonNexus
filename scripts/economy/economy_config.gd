class_name EconomyConfig
extends RefCounted

## Centralized economic balancing constants for NEON NEXUS: BILLIONAIRE CITY.
## All simulation curves, caps, payback targets, and scaling factors are tuned here.

# --- Staffing & Automation ---
## Unstaffed baseline efficiency before Automation research/Robotics.
## Kept at 0.12 so unstaffed commercial businesses operate at a loss until staffed!
const BASE_AUTOMATION_FLOOR: float = 0.12
const MAX_AUTOMATION_FLOOR: float = 0.72
const MAX_STAFF_COVERAGE_RATIO: float = 1.25
const SKILL_PRODUCTIVITY_STEP: float = 0.16
const ROLE_MATCH_BONUS: float = 0.12
const SHIFT_MANAGER_BONUS: float = 0.08
const MAX_EMPLOYEE_PRODUCTIVITY: float = 2.00

## Maps each employee specialty role to sectors granting ROLE_MATCH_BONUS.
const ROLE_SECTOR_MATCH: Dictionary = {
	"Retail Associate": ["Retail"],
	"Hospitality Lead": ["Food", "Entertainment"],
	"Supply Analyst": ["Industrial", "Retail"],
	"Operations Tech": ["Industrial", "Civic"],
	"Systems Engineer": ["Technology"],
	"Finance Associate": ["Financial"],
	"Automation Specialist": ["Technology", "Industrial"],
	"Shift Manager": ["ALL"],
}

# --- Business Operations & Pricing Strategy ---
const PAUSED_MAINTENANCE_MULT: float = 0.35
const PRICING_NAMES: Array[String] = ["Budget", "Standard", "Premium"]
const PRICING_DEMAND_MULTS: Array[float] = [1.18, 1.00, 0.86]
const PRICING_MARGIN_MULTS: Array[float] = [0.88, 1.00, 1.16]

# --- Macro Synergy Caps (Prevent Late-Game Exponential Runaway) ---
const MAX_LOGISTICS_BONUS: float = 0.50
const MAX_FINANCE_SYNERGY: float = 1.00
const MAX_COST_REDUCTION: float = 0.40
const MAX_RESOURCE_DISCOUNT: float = 0.45
const MAX_SALARY_DISCOUNT: float = 0.30
const MAX_CONSTRUCTION_DISCOUNT: float = 0.30

# --- Demand, Saturation, Capacity & Population ---
const DEMAND_BASE: float = 0.86
const DEMAND_POP_DIVISOR: float = 1800.0
const DEMAND_POP_CAP: float = 0.65
const DEMAND_MIN: float = 0.55
const DEMAND_MAX: float = 2.40
const STAGE6_DEMAND_BONUS: float = 0.18
const CAPACITY_FLEX_MULT: float = 1.15
const SATURATION_FREE_COUNT: int = 2
const SATURATION_STEP: float = 0.06
const SATURATION_MAX_PENALTY: float = 0.18

# --- Supply Chain ---
const SUPPLY_DEMAND_FACTOR: float = 0.14
const SUPPLY_GRACE_RATIO: float = 0.94
const SUPPLY_BOTTLENECK_THRESHOLD: float = 0.55
const SUPPLY_MAX_BONUS_RATIO: float = 1.28
const SUPPLY_MAX_COST_DISCOUNT: float = 0.25

# --- Level Scaling ---
const LEVEL_REVENUE_MULTS: Array[float] = [1.0, 1.65, 2.45, 3.45, 4.75]
const LEVEL_MAINT_STEP: float = 0.60
const UPGRADE_COST_BASE: float = 1.05
const UPGRADE_COST_EXP: float = 1.85

# --- Research Progression ---
const RESEARCH_CANCEL_CASH_REFUND: float = 0.75
const RESEARCH_MAX_SPEED_MULT: float = 1.75
const RESEARCH_CONFIRM_CASH_THRESHOLD: float = 50000.0

# --- Property, Loans & Salvage ---
const PROPERTY_TAX_RATE: float = 0.015
const BASE_LOAN_INTEREST_DAILY: float = 0.020
const MIN_LOAN_INTEREST_DAILY: float = 0.005
const DEMOLISH_SALVAGE_RATIO: float = 0.45
const CAPITALIZED_PROFIT_VALUATION_MULT: float = 5.5

# --- Rivals Tapered Growth & Competitive Pressure ---
## Prevents rivals from compounding to unreachable billions on long saves.
const RIVAL_MAX_VALUATION_MULT: float = 4.5
const RIVAL_IMPLIED_REV_FACTOR: float = 0.018
const RIVAL_MIN_PRESSURE: float = 0.02
const RIVAL_BUYOUT_MULT: float = 1.15
