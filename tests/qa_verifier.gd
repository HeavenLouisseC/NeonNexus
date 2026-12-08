class_name QAVerifier
extends RefCounted

## Deterministic QA verification suite validating economy math, invalid placement,
## employee management, building upgrades, supply chain synergy, research effects,
## bank loans, and versioned save/load integrity without duplication.


static func run_all() -> Dictionary:
	var results: Array[Dictionary] = []
	var passed: int = 0
	var failed: int = 0

	var tests: Array[Callable] = [
		_test_initial_state,
		_test_invalid_and_valid_construction,
		_test_employee_hiring_and_training,
		_test_deterministic_economy_24h,
		_test_upgrades_and_supply_synergy,
		_test_research_and_loans,
		_test_save_load_no_duplication,
	]

	for fn in tests:
		var r: Dictionary = fn.call()
		results.append(r)
		if bool(r.get("ok", false)):
			passed += 1
		else:
			failed += 1
		print("[QA] %s: %s — %s" % [str(r["name"]), "PASS" if bool(r["ok"]) else "FAIL", str(r["detail"])])

	# Leave game in a clean fresh state after automated checks
	GameState.new_game(true)
	return {"passed": passed, "failed": failed, "total": results.size(), "results": results}


static func _test_initial_state() -> Dictionary:
	GameState.new_game(true)
	var ok: bool = (
		is_equal_approx(GameState.cash, GameState.STARTING_CASH)
		and GameState.day == 1
		and GameState.plots.size() == 48
		and bool(GameState.plots["neon_quarter_0_0"]["owned"])
		and GameState.buildings.is_empty()
	)
	return {
		"name": "Initial State",
		"ok": ok,
		"detail": "cash=%.0f, plots=%d, starter_owned=%s" % [GameState.cash, GameState.plots.size(), str(GameState.plots["neon_quarter_0_0"]["owned"])],
	}


static func _test_invalid_and_valid_construction() -> Dictionary:
	GameState.new_game(true)
	var cash0: float = GameState.cash
	# 1. Must reject building on locked district plot
	var locked_ok: bool = GameState.construct_building("apex_spire_0_0", "convenience_store")
	# 2. Must reject building on unowned plot in starter district
	var unowned_ok: bool = GameState.construct_building("neon_quarter_1_0", "convenience_store")
	# 3. Must succeed on owned starter plot
	var valid_ok: bool = GameState.construct_building("neon_quarter_0_0", "convenience_store")
	var cash_after: float = GameState.cash
	# 4. Must reject overlapping build on occupied plot
	var overlap_ok: bool = GameState.construct_building("neon_quarter_0_0", "coffee_shop")

	var ok: bool = (
		not locked_ok
		and not unowned_ok
		and valid_ok
		and not overlap_ok
		and is_equal_approx(cash_after, cash0 - 4000.0)
		and GameState.buildings.size() == 1
	)
	return {
		"name": "Construction & Invalid Placement Guard",
		"ok": ok,
		"detail": "locked=%s unowned=%s valid=%s overlap=%s cash=%.0f->%.0f" % [str(locked_ok), str(unowned_ok), str(valid_ok), str(overlap_ok), cash0, cash_after],
	}


static func _test_employee_hiring_and_training() -> Dictionary:
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	var fin_before: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var eff_before: float = float(fin_before["staff_efficiency"])

	var h1: bool = GameState.quick_hire_for_plot("neon_quarter_0_0")
	var h2: bool = GameState.quick_hire_for_plot("neon_quarter_0_0")
	var fin_after: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var eff_after: float = float(fin_after["staff_efficiency"])

	var emp0_id: String = str(GameState.employees[0]["id"])
	var sk_before: int = int(GameState.employees[0]["skill"])
	var trained: bool = GameState.train_employee(emp0_id)
	var sk_after: int = int(GameState.employees[0]["skill"])

	var ok: bool = (
		h1 and h2
		and GameState.employees.size() == 2
		and eff_after > eff_before + 0.5
		and trained
		and sk_after == sk_before + 1
	)
	return {
		"name": "Employee Recruitment, Staffing & Training",
		"ok": ok,
		"detail": "eff=%.2f->%.2f, skill=%d->%d, employees=%d" % [eff_before, eff_after, sk_before, sk_after, GameState.employees.size()],
	}


static func _test_deterministic_economy_24h() -> Dictionary:
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")

	var snap_before: Dictionary = EconomyManager.recalculate_snapshot()
	var expected_rev: float = float(snap_before["revenue"])
	var expected_exp: float = float(snap_before["expenses"])
	var expected_profit: float = float(snap_before["net_profit"])
	var cash_start: float = GameState.cash

	# Advance exactly 24 simulated hours (1 full day)
	EconomyManager.debug_simulate_hours(24)

	var actual_delta: float = GameState.cash - cash_start
	var err: float = absf(actual_delta - expected_profit)
	var ok: bool = (
		GameState.day == 2
		and expected_profit > 500.0
		and err < 15.0
		and GameState.daily_history.size() == 1
		and is_equal_approx(GameState.lifetime_revenue, expected_rev)
	)
	return {
		"name": "Deterministic 24h Economy Simulation",
		"ok": ok,
		"detail": "rev=%.1f exp=%.1f expected_profit=%.1f actual_cash_delta=%.1f err=%.2f day=%d" % [
			expected_rev, expected_exp, expected_profit, actual_delta, err, GameState.day
		],
	}


static func _test_upgrades_and_supply_synergy() -> Dictionary:
	GameState.new_game(true)
	GameState.add_cash(150000.0, false)
	GameState.current_stage = 3
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")

	var rev_lv1: float = float(EconomyManager.calculate_building_financials("neon_quarter_0_0")["daily_revenue"])
	var up_ok: bool = GameState.upgrade_building("neon_quarter_0_0")
	var rev_lv2: float = float(EconomyManager.calculate_building_financials("neon_quarter_0_0")["daily_revenue"])

	# Now unlock Harbor Industrial & build a Logistics Warehouse to verify citywide supply synergy!
	var sup_before: float = float(EconomyManager.calculate_building_financials("neon_quarter_0_0")["supply_efficiency"])
	GameState.unlock_district("harbor_industrial")
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.construct_building("harbor_industrial_0_0", "warehouse")
	var sup_after: float = float(EconomyManager.calculate_building_financials("neon_quarter_0_0")["supply_efficiency"])

	var ok: bool = up_ok and rev_lv2 > rev_lv1 * 1.15 and sup_after > sup_before + 0.05
	return {
		"name": "Building Upgrades & Supply Chain Synergy",
		"ok": ok,
		"detail": "lv1_rev=%.0f lv2_rev=%.0f supply_eff=%.2f->%.2f" % [rev_lv1, rev_lv2, sup_before, sup_after],
	}


static func _test_research_and_loans() -> Dictionary:
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	var fin_pre: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var rev_pre: float = float(fin_pre["daily_revenue"])
	var maint_pre: float = float(fin_pre["maintenance"])

	var res_ok: bool = ProgressionManager.unlock_research("lean_ops")
	var fin_post: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var rev_post: float = float(fin_post["daily_revenue"])
	var maint_post: float = float(fin_post["maintenance"])

	var cash_pre_loan: float = GameState.cash
	var loan_ok: bool = GameState.take_loan(10000.0)
	var cash_post_loan: float = GameState.cash
	var repay_ok: bool = GameState.repay_loan(10000.0)

	var ok: bool = (
		res_ok
		and rev_post > rev_pre * 1.05
		and maint_post < maint_pre * 0.95
		and loan_ok and repay_ok
		and is_equal_approx(cash_post_loan, cash_pre_loan + 10000.0)
		and is_equal_approx(GameState.loan_balance, 0.0)
	)
	return {
		"name": "Research Modifiers & Bank Loans",
		"ok": ok,
		"detail": "rev=%.0f->%.0f maint=%.0f->%.0f loan_bal=%.0f" % [rev_pre, rev_post, maint_pre, maint_post, GameState.loan_balance],
	}


static func _test_save_load_no_duplication() -> Dictionary:
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.upgrade_building("neon_quarter_0_0")
	ProgressionManager.unlock_research("lean_ops")

	var expected_cash: float = GameState.cash
	var expected_buildings: int = GameState.buildings.size()
	var expected_emps: int = GameState.employees.size()
	var expected_lv: int = int(GameState.buildings["neon_quarter_0_0"]["level"])

	var test_path: String = "user://saves/qa_test_save.json"
	var saved: bool = SaveManager.save_game(test_path, true)

	# Corrupt live memory & verify load restores cleanly with ZERO duplication
	GameState.new_game(true)
	var loaded1: bool = SaveManager.load_game(test_path)
	var loaded2: bool = SaveManager.load_game(test_path) # Double-load stress test!

	DirAccess.remove_absolute(test_path)
	var ok: bool = (
		saved and loaded1 and loaded2
		and is_equal_approx(GameState.cash, expected_cash)
		and GameState.buildings.size() == expected_buildings
		and GameState.employees.size() == expected_emps
		and int(GameState.buildings["neon_quarter_0_0"]["level"]) == expected_lv
		and GameState.has_research("lean_ops")
	)
	return {
		"name": "Versioned Save/Load & Double-Load Integrity",
		"ok": ok,
		"detail": "cash=%.0f bld=%d emp=%d lv=%d research=%s" % [
			GameState.cash, GameState.buildings.size(), GameState.employees.size(),
			int(GameState.buildings.get("neon_quarter_0_0", {}).get("level", 0)), str(GameState.has_research("lean_ops"))
		],
	}
