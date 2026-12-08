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

# --- Macro Synergy Caps (Prevent Late-Game Exponential Runaway) ---
const MAX_LOGISTICS_BONUS: float = 0.50
const MAX_FINANCE_SYNERGY: float = 1.00
const MAX_COST_REDUCTION: float = 0.40
const MAX_RESOURCE_DISCOUNT: float = 0.45
const MAX_SALARY_DISCOUNT: float = 0.30
const MAX_CONSTRUCTION_DISCOUNT: float = 0.30

# --- Demand & Population ---
const DEMAND_BASE: float = 0.86
const DEMAND_POP_DIVISOR: float = 1800.0
const DEMAND_POP_CAP: float = 0.65
const DEMAND_MIN: float = 0.55
const STAGE6_DEMAND_BONUS: float = 0.18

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

# --- Property, Loans & Salvage ---
const PROPERTY_TAX_RATE: float = 0.015
const BASE_LOAN_INTEREST_DAILY: float = 0.020
const MIN_LOAN_INTEREST_DAILY: float = 0.005
const DEMOLISH_SALVAGE_RATIO: float = 0.45
const CAPITALIZED_PROFIT_VALUATION_MULT: float = 5.5

# --- Rivals Tapered Growth ---
## Prevents rivals from compounding to unreachable billions on long saves.
const RIVAL_MAX_VALUATION_MULT: float = 4.5
