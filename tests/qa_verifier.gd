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
		_test_unstaffed_loss_and_landmark_cap,
		_test_tapered_rival_growth,
		_test_living_city_density_and_activity,
		_test_procedural_audio_and_settings,
		_test_day_night_illumination,
		_test_phase12_blender_assets_integrity,
		_test_phase12_procedural_fallback_parity,
		_test_phase12_custom_emission_and_ghost,
		_test_phase13_complete_building_library,
		_test_phase13_harbor_and_skyline_assets,
		_test_phase13_procedural_fallback_parity,
		_test_phase13_emission_and_skyline_noninteractive,
		_test_phase14_merged_building_cache_and_isolation,
		_test_phase14_batched_world_and_quality_presets,
		_test_phase14_economy_determinism_and_settings_roundtrip,
		_test_phase15_business_ops_pricing_and_health,
		_test_phase15_employee_roles_and_assignment_guards,
		_test_phase15_demand_saturation_and_district_gates,
		_test_phase15_timed_research_lifecycle_and_cancel,
		_test_phase15_rivals_determinism_pressure_and_buyout,
		_test_phase15_multicriteria_stage_and_objectives,
		_test_phase15_save_v2_and_v1_migration_integrity,
		_test_phase15_long_run_economy_bounds_30_days,
		_test_phase15_platform_manager_capabilities,
		_test_phase15_touch_camera_pan_pinch_and_bounds,
		_test_phase15_touch_selection_and_placement_confirm,
		_test_phase15_android_lifecycle_pause_resume_and_tick_guard,
		_test_phase15_atomic_save_cross_platform_parity,
		_test_phase15_mobile_presets_and_economy_parity,
	]

	for fn in tests:
		var r: Dictionary = fn.call()
		results.append(r)
		if bool(r.get("ok", false)):
			passed += 1
		else:
			failed += 1
		print("[QA] %s: %s — %s" % [str(r["name"]), "PASS" if bool(r["ok"]) else "FAIL", str(r["detail"])])

	var audit: Dictionary = run_economy_and_perf_audit()
	# Leave game in a clean fresh state after automated checks
	GameState.new_game(true)
	return {"passed": passed, "failed": failed, "total": results.size(), "results": results, "audit": audit}


## Comprehensive Phase 10 Economy & Performance Audit Probe
static func run_economy_and_perf_audit() -> Dictionary:
	var perf_idle: Dictionary = _sample_perf()

	# 1. Per-business ROI & unstaffed profitability check across all 23 businesses
	var biz_report: Array[Dictionary] = []
	for def in BusinessCatalog.get_all_definitions():
		GameState.new_game(false)
		GameState.current_stage = 6
		GameState.add_cash(10_000_000.0, false)
		GameState.construct_building("neon_quarter_0_0", def.id)
		var fin_unstaffed: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
		var unstaffed_profit: float = float(fin_unstaffed["daily_profit"])
		# Staff to required amount
		var req: int = def.get_required_employees(1)
		if req > 12:
			GameState.unlocked_research.append("hr_academy")
			GameState.unlocked_research.append("executive_synergy")
		for _i in range(req):
			GameState.quick_hire_for_plot("neon_quarter_0_0")
		var fin_staffed: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
		var staffed_profit: float = float(fin_staffed["daily_profit"])
		var payback_days: float = def.construction_cost / maxf(1.0, staffed_profit)
		biz_report.append({
			"id": def.id,
			"stage": def.unlock_stage,
			"cost": def.construction_cost,
			"unstaffed_profit": round(unstaffed_profit),
			"staffed_profit": round(staffed_profit),
			"payback_days": snappedf(payback_days, 0.1),
		})

	# 2. 60-day Rival Valuation Projection
	GameState.new_game(false)
	for d in range(60):
		ProgressionManager.on_new_day(d + 2, {"revenue": 5000.0})
	var rival_day60: Array[Dictionary] = []
	for rv in GameState.rivals:
		rival_day60.append({"name": rv["name"], "day60_val": round(float(rv["valuation"]))})

	# 3. Stress-test 24 built businesses (multi-level Lv1-Lv5) for performance telemetry
	GameState.new_game(true)
	GameState.current_stage = 6
	GameState.add_cash(50_000_000.0, false)
	for did in ["harbor_industrial", "midtown_commerce", "apex_spire"]:
		GameState.unlock_district(did)
	var defs: Array[BusinessDefinition] = BusinessCatalog.get_all_definitions()
	var plot_keys: Array = GameState.plots.keys()
	var built: int = 0
	for i in range(mini(24, plot_keys.size())):
		var pid: String = str(plot_keys[i])
		GameState.purchase_plot(pid)
		var def: BusinessDefinition = defs[i % defs.size()]
		if GameState.construct_building(pid, def.id):
			var target_lv: int = 1 + (i % 5)
			for _lv in range(1, target_lv):
				GameState.upgrade_building(pid)
			built += 1

	var late_snap: Dictionary = EconomyManager.recalculate_snapshot()
	var perf_heavy: Dictionary = _sample_perf()

	GameState.new_game(true)
	return {
		"perf_idle": perf_idle,
		"perf_heavy_24bld": perf_heavy,
		"built_stress_count": built,
		"late_daily_rev": round(float(late_snap["revenue"])),
		"late_daily_profit": round(float(late_snap["net_profit"])),
		"rival_day60": rival_day60,
		"businesses_sample": biz_report,
	}


static func _sample_perf() -> Dictionary:
	return {
		"fps": snappedf(Performance.get_monitor(Performance.TIME_FPS), 0.1),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"mem_static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
	}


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
	GameState.quick_hire_for_plot("neon_quarter_0_0")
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


static func _test_unstaffed_loss_and_landmark_cap() -> Dictionary:
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	var unstaffed_prof: float = float(EconomyManager.calculate_building_financials("neon_quarter_0_0")["daily_profit"])

	# Verify flagship landmark limit (corporate_hq max_instances = 2)
	GameState.current_stage = 5
	GameState.add_cash(15_000_000.0, false)
	GameState.purchase_plot("neon_quarter_1_0")
	GameState.purchase_plot("neon_quarter_0_1")
	GameState.purchase_plot("neon_quarter_1_1")
	var c1: bool = GameState.construct_building("neon_quarter_1_0", "corporate_hq")
	var c2: bool = GameState.construct_building("neon_quarter_0_1", "corporate_hq")
	var c3: bool = GameState.construct_building("neon_quarter_1_1", "corporate_hq")

	var ok: bool = (unstaffed_prof < 0.0 and c1 and c2 and not c3)
	return {
		"name": "Unstaffed Loss Pressure & Flagship Landmark Cap",
		"ok": ok,
		"detail": "unstaffed_profit=%.0f corp_hq_builds=%s/%s/%s" % [unstaffed_prof, str(c1), str(c2), str(c3)],
	}


static func _test_tapered_rival_growth() -> Dictionary:
	GameState.new_game(true)
	for d in range(90):
		ProgressionManager.on_new_day(d + 2, {"revenue": 5000.0})
	var all_capped: bool = true
	var helios_val: float = 0.0
	for rv in GameState.rivals:
		var cap: float = float(rv.get("base_valuation", 1.0)) * EconomyConfig.RIVAL_MAX_VALUATION_MULT + 100.0
		if float(rv["valuation"]) > cap:
			all_capped = false
		if str(rv["id"]) == "helios_cap":
			helios_val = float(rv["valuation"])
	return {
		"name": "Tapered 90-Day Rival Valuation Cap",
		"ok": all_capped and helios_val > 3_200_000.0 and helios_val <= 14_500_000.0,
		"detail": "helios_day90=%.0f all_within_cap=%s" % [helios_val, str(all_capped)],
	}


static func _test_living_city_density_and_activity() -> Dictionary:
	GameState.new_game(true)
	GameState.current_stage = 4
	GameState.add_cash(500_000.0, false)
	GameState.unlock_district("harbor_industrial")
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.purchase_plot("harbor_industrial_1_0")
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.construct_building("harbor_industrial_0_0", "manufacturing_plant")
	GameState.construct_building("harbor_industrial_1_0", "warehouse")

	var sim := LivingCitySim.new()
	var prev_dens: int = AudioManager.env_density
	var prev_vfx: bool = AudioManager.vfx_enabled
	AudioManager.vfx_enabled = true

	AudioManager.env_density = 0
	sim.setup(false)
	var low_s: Dictionary = sim.get_active_stats()

	AudioManager.env_density = 1
	sim.refresh_from_city_state()
	var med_s: Dictionary = sim.get_active_stats()

	AudioManager.env_density = 2
	sim.refresh_from_city_state()
	var high_s: Dictionary = sim.get_active_stats()

	sim.free()
	AudioManager.env_density = prev_dens
	AudioManager.vfx_enabled = prev_vfx

	var ok: bool = (
		int(low_s["pedestrians"]) < int(med_s["pedestrians"])
		and int(med_s["pedestrians"]) < int(high_s["pedestrians"])
		and int(low_s["vehicles"]) < int(med_s["vehicles"])
		and int(med_s["vehicles"]) < int(high_s["vehicles"])
		and int(med_s["steam_puffs"]) > 0
		and int(med_s["drones"]) > 0
	)
	return {
		"name": "Living City Density & Business Activity",
		"ok": ok,
		"detail": "peds=%d/%d/%d vehs=%d/%d/%d steam=%d drones=%d" % [
			int(low_s["pedestrians"]), int(med_s["pedestrians"]), int(high_s["pedestrians"]),
			int(low_s["vehicles"]), int(med_s["vehicles"]), int(high_s["vehicles"]),
			int(med_s["steam_puffs"]), int(med_s["drones"])
		],
	}


static func _test_procedural_audio_and_settings() -> Dictionary:
	var required_sfx: Array[String] = [
		"click", "build", "upgrade", "cash", "error", "notify",
		"research", "achievement", "land_buy", "hire", "district", "menu_transition",
	]
	var missing: int = 0
	for k in required_sfx:
		if not AudioManager._streams.has(k):
			missing += 1

	var orig_music: float = AudioManager.music_volume
	var orig_amb: float = AudioManager.ambient_volume
	var orig_dens: int = AudioManager.env_density
	AudioManager.music_volume = 0.65
	AudioManager.ambient_volume = 0.55
	AudioManager.env_density = 2
	AudioManager.save_settings()
	AudioManager.music_volume = 0.1
	AudioManager.ambient_volume = 0.1
	AudioManager.env_density = 0
	AudioManager.load_settings()

	var ok: bool = (
		missing == 0
		and is_equal_approx(AudioManager.music_volume, 0.65)
		and is_equal_approx(AudioManager.ambient_volume, 0.55)
		and AudioManager.env_density == 2
	)
	# Restore user defaults cleanly
	AudioManager.music_volume = orig_music
	AudioManager.ambient_volume = orig_amb
	AudioManager.env_density = orig_dens
	AudioManager.save_settings()
	return {
		"name": "4-Channel Procedural Audio & Settings Persistence",
		"ok": ok,
		"detail": "sfx_count=%d missing=%d music_roundtrip=ok" % [AudioManager._streams.size(), missing],
	}


static func _test_day_night_illumination() -> Dictionary:
	var dummy := Node3D.new()
	var def: BusinessDefinition = BusinessCatalog.get_definition("coffee_shop")
	BuildingMeshBuilder.build_building(dummy, def, 2)
	BuildingMeshBuilder.set_night_factor(0.0)
	var day_e: float = BuildingMeshBuilder._window_mats[0].emission_energy_multiplier if not BuildingMeshBuilder._window_mats.is_empty() else 0.0
	BuildingMeshBuilder.set_night_factor(1.0)
	var night_e: float = BuildingMeshBuilder._window_mats[0].emission_energy_multiplier if not BuildingMeshBuilder._window_mats.is_empty() else 0.0
	dummy.free()
	var ok: bool = (night_e > day_e * 2.5 and day_e > 0.0)
	return {
		"name": "Dynamic Day/Night Window Illumination",
		"ok": ok,
		"detail": "window_emit day=%.2f -> night=%.2f" % [day_e, night_e],
	}


static func _test_phase12_blender_assets_integrity() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	var sig_ids: Array[String] = [
		"convenience_store", "coffee_shop", "manufacturing_plant",
		"arcade", "tech_hq", "bank", "corporate_hq",
	]
	var bld_ok: int = 0
	var rising_ok: int = 0
	for bid in sig_ids:
		var def := BusinessCatalog.get_definition(bid)
		var prev_h: float = 0.0
		var all_glb: bool = true
		var strictly_up: bool = true
		for lv in range(1, 6):
			var holder := Node3D.new()
			var h: float = BuildingMeshBuilder.build_building(holder, def, lv)
			if str(holder.get_meta("asset_source", "")) != "blender_glb":
				all_glb = false
			if h <= prev_h:
				strictly_up = false
			prev_h = h
			holder.free()
		if all_glb:
			bld_ok += 1
		if strictly_up:
			rising_ok += 1

	var veh_ok: bool = AssetRegistry.has_all_vehicles()
	var ped_ok: bool = AssetRegistry.has_pedestrian_kit()
	var prop_ok: int = 0
	for pid in AssetRegistry.PROP_ASSETS:
		if AssetRegistry.get_prop_scene(str(pid)) != null:
			prop_ok += 1

	var ok: bool = (bld_ok == 7 and rising_ok == 7 and veh_ok and ped_ok and prop_ok >= 8)
	return {
		"name": "Phase 12 Blender GLB Asset Integrity (Baseline Assets)",
		"ok": ok,
		"detail": "buildings=%d/7 rising=%d/7 vehicles=%s peds=%s props=%d/%d" % [
			bld_ok, rising_ok, str(veh_ok), str(ped_ok), prop_ok, AssetRegistry.PROP_ASSETS.size()
		],
	}


static func _test_phase12_procedural_fallback_parity() -> Dictionary:
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	var fin_custom: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var def := BusinessCatalog.get_definition("convenience_store")

	# Deliberate missing path test must fail safely and return null
	var missing_scene := AssetRegistry.load_scene("res://assets/3d/buildings/nonexistent_fallback_test.glb")

	# Deliberate full procedural fallback mode
	AssetRegistry.force_procedural_fallback = true
	var fb_bldg := Node3D.new()
	var fb_h: float = BuildingMeshBuilder.build_building(fb_bldg, def, 3)
	var bldg_src: String = str(fb_bldg.get_meta("asset_source", ""))
	fb_bldg.free()

	var sim := LivingCitySim.new()
	sim.setup(false)
	var sim_stats: Dictionary = sim.get_active_stats()
	sim.free()

	var fin_fb: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	AssetRegistry.force_procedural_fallback = false

	var ok: bool = (
		missing_scene == null
		and bldg_src == "procedural_fallback"
		and fb_h > 3.0
		and str(sim_stats.get("vehicle_source", "")) == "procedural_fallback"
		and str(sim_stats.get("pedestrian_source", "")) == "procedural_fallback"
		and is_equal_approx(float(fin_custom["daily_revenue"]), float(fin_fb["daily_revenue"]))
		and is_equal_approx(float(fin_custom["daily_profit"]), float(fin_fb["daily_profit"]))
	)
	return {
		"name": "Phase 12 Procedural Fallback & Economy Parity",
		"ok": ok,
		"detail": "bldg=%s veh=%s ped=%s rev_match=%s profit_match=%s" % [
			bldg_src, str(sim_stats.get("vehicle_source", "")), str(sim_stats.get("pedestrian_source", "")),
			str(is_equal_approx(float(fin_custom["daily_revenue"]), float(fin_fb["daily_revenue"]))),
			str(is_equal_approx(float(fin_custom["daily_profit"]), float(fin_fb["daily_profit"])))
		],
	}


static func _test_phase12_custom_emission_and_ghost() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	var def := BusinessCatalog.get_definition("tech_hq")
	var holder := Node3D.new()
	BuildingMeshBuilder.build_building(holder, def, 4)
	var src: String = str(holder.get_meta("asset_source", ""))
	BuildingMeshBuilder.set_night_factor(0.0)
	var day_e: float = BuildingMeshBuilder._window_mats[0].emission_energy_multiplier if not BuildingMeshBuilder._window_mats.is_empty() else 0.0
	BuildingMeshBuilder.set_night_factor(1.0)
	var night_e: float = BuildingMeshBuilder._window_mats[0].emission_energy_multiplier if not BuildingMeshBuilder._window_mats.is_empty() else 0.0
	holder.free()

	var ghost := BuildingMeshBuilder.build_preview_ghost(def)
	BuildingMeshBuilder.tint_ghost(ghost, false)
	var ghost_ok: bool = (ghost != null and ghost.get_child_count() > 0)
	if ghost != null:
		ghost.free()

	var ok: bool = (src == "blender_glb" and night_e > day_e * 2.5 and ghost_ok)
	return {
		"name": "Phase 12 Custom GLB Night Emission & Ghost Preview",
		"ok": ok,
		"detail": "src=%s emit=%.2f->%.2f ghost=%s" % [src, day_e, night_e, str(ghost_ok)],
	}


static func _compute_min_y_recursive(node: Node, parent_xform: Transform3D) -> float:
	var xform: Transform3D = parent_xform
	if node is Node3D and node.name != "CustomModelRoot":
		xform = parent_xform * (node as Node3D).transform
	var min_y: float = 1e9
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visible:
			var aabb: AABB = mi.mesh.get_aabb()
			for i in range(8):
				var corner: Vector3 = xform * aabb.get_endpoint(i)
				if corner.y < min_y:
					min_y = corner.y
	for ch in node.get_children():
		var cy: float = _compute_min_y_recursive(ch, xform)
		if cy < min_y:
			min_y = cy
	return min_y


static func _test_phase13_complete_building_library() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	var new_ids: Array[String] = ["warehouse", "farm", "residential_tower"]
	var new_ok: int = 0
	var grounded_ok: int = 0
	var ghost_ok: int = 0

	for bid in new_ids:
		var def := BusinessCatalog.get_definition(bid)
		var prev_h: float = 0.0
		var tiers_ok: bool = true
		var is_grounded: bool = true
		for lv in range(1, 6):
			var holder := Node3D.new()
			var h: float = BuildingMeshBuilder.build_building(holder, def, lv)
			if str(holder.get_meta("asset_source", "")) != "blender_glb":
				tiers_ok = false
			if h <= prev_h:
				tiers_ok = false
			var min_y: float = _compute_min_y_recursive(holder, Transform3D.IDENTITY)
			if min_y < -0.05 or min_y > 0.08:
				is_grounded = false
			prev_h = h
			holder.free()
		if tiers_ok:
			new_ok += 1
		if is_grounded:
			grounded_ok += 1
		var g := BuildingMeshBuilder.build_preview_ghost(def)
		if g != null and g.get_child_count() > 0:
			ghost_ok += 1
		if g != null:
			g.free()

	# Verify ALL 23 businesses in BusinessCatalog now resolve cleanly to custom Blender GLBs!
	var all_23_glb: int = 0
	var all_defs: Array[BusinessDefinition] = BusinessCatalog.get_all_definitions()
	for def in all_defs:
		var holder := Node3D.new()
		var h: float = BuildingMeshBuilder.build_building(holder, def, 1)
		if str(holder.get_meta("asset_source", "")) == "blender_glb" and h > 1.5:
			all_23_glb += 1
		holder.free()

	var ok: bool = (new_ok == 3 and grounded_ok == 3 and ghost_ok == 3 and all_23_glb == all_defs.size())
	return {
		"name": "Phase 13 Complete 10-Category Building Library (All 23 Businesses)",
		"ok": ok,
		"detail": "new3=%d/3 grounded=%d/3 ghosts=%d/3 all_businesses=%d/%d" % [
			new_ok, grounded_ok, ghost_ok, all_23_glb, all_defs.size()
		],
	}


static func _test_phase13_harbor_and_skyline_assets() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	var harbor_ids: Array[String] = ["harbor_crane", "container_stacker", "harbor_loading_equipment"]
	var harbor_ok: int = 0
	for pid in harbor_ids:
		var m: Mesh = AssetRegistry.get_prop_mesh(pid)
		if m != null:
			var aabb: AABB = m.get_aabb()
			if aabb.size.length() > 1.0 and aabb.position.y >= -0.06 and aabb.position.y <= 0.08 and m.get_surface_count() >= 2:
				harbor_ok += 1

	var sky_ok: int = 0
	for sid in AssetRegistry.SKYLINE_ASSETS:
		var sm: Mesh = AssetRegistry.get_skyline_mesh(str(sid))
		if sm != null:
			var aabb: AABB = sm.get_aabb()
			if aabb.size.y > 1.0 and aabb.position.y >= -0.05 and sm.get_surface_count() == 3:
				sky_ok += 1

	var ok: bool = (harbor_ok == 3 and sky_ok == 4 and AssetRegistry.has_all_skyline_assets())
	return {
		"name": "Phase 13 Harbor Equipment & Distant Skyline GLB Bounds",
		"ok": ok,
		"detail": "harbor_props=%d/3 skyline_archetypes=%d/4" % [harbor_ok, sky_ok],
	}


static func _test_phase13_procedural_fallback_parity() -> Dictionary:
	GameState.new_game(true)
	GameState.current_stage = 4
	GameState.add_cash(200_000.0, false)
	GameState.unlock_district("harbor_industrial")
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.purchase_plot("harbor_industrial_1_0")
	GameState.construct_building("harbor_industrial_0_0", "warehouse")
	GameState.construct_building("harbor_industrial_1_0", "farm")
	GameState.construct_building("neon_quarter_0_0", "residential_tower")
	for pid in ["harbor_industrial_0_0", "harbor_industrial_1_0", "neon_quarter_0_0"]:
		GameState.quick_hire_for_plot(pid)

	var snap_custom: Dictionary = EconomyManager.recalculate_snapshot()

	AssetRegistry.force_procedural_fallback = true
	var fb_blds_ok: int = 0
	for bid in ["warehouse", "farm", "residential_tower"]:
		var holder := Node3D.new()
		var h: float = BuildingMeshBuilder.build_building(holder, BusinessCatalog.get_definition(bid), 3)
		if str(holder.get_meta("asset_source", "")) == "procedural_fallback" and h > 2.5:
			fb_blds_ok += 1
		holder.free()

	var crane_fb_null: bool = (AssetRegistry.get_prop_mesh("harbor_crane") == null)
	var sky_fb_false: bool = (not AssetRegistry.has_all_skyline_assets())
	var snap_fb: Dictionary = EconomyManager.recalculate_snapshot()
	AssetRegistry.force_procedural_fallback = false

	var rev_match: bool = is_equal_approx(float(snap_custom["revenue"]), float(snap_fb["revenue"]))
	var prof_match: bool = is_equal_approx(float(snap_custom["net_profit"]), float(snap_fb["net_profit"]))
	var ok: bool = (fb_blds_ok == 3 and crane_fb_null and sky_fb_false and rev_match and prof_match)
	return {
		"name": "Phase 13 Procedural Fallback Parity (Buildings, Harbor & Skyline)",
		"ok": ok,
		"detail": "fb_blds=%d/3 crane_fb=%s sky_fb=%s rev_match=%s profit_match=%s" % [
			fb_blds_ok, str(crane_fb_null), str(sky_fb_false), str(rev_match), str(prof_match)
		],
	}


static func _test_phase13_emission_and_skyline_noninteractive() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	var h_res := Node3D.new()
	BuildingMeshBuilder.build_building(h_res, BusinessCatalog.get_definition("residential_tower"), 4)
	var h_farm := Node3D.new()
	BuildingMeshBuilder.build_building(h_farm, BusinessCatalog.get_definition("farm"), 4)
	BuildingMeshBuilder.set_night_factor(0.0)
	var day_e: float = BuildingMeshBuilder._window_mats[0].emission_energy_multiplier if not BuildingMeshBuilder._window_mats.is_empty() else 0.0
	BuildingMeshBuilder.set_night_factor(1.0)
	var night_e: float = BuildingMeshBuilder._window_mats[0].emission_energy_multiplier if not BuildingMeshBuilder._window_mats.is_empty() else 0.0
	h_res.free()
	h_farm.free()

	# Build a lightweight CityWorld skyline fragment and verify 4 MultiMesh batches with ZERO physics colliders!
	var cw := CityWorld.new()
	var env_root := Node3D.new()
	cw._build_distant_skyline(env_root)
	var batches: int = cw.custom_skyline_batches
	var physics_count: int = 0
	var stack: Array[Node] = [env_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CollisionObject3D or n is CollisionShape3D:
			physics_count += 1
		for ch in n.get_children():
			stack.append(ch)
	env_root.free()
	cw.free()

	var ok: bool = (night_e > day_e * 2.5 and batches == 4 and physics_count == 0)
	return {
		"name": "Phase 13 Day/Night Emission & Non-Interactive Batched Skyline",
		"ok": ok,
		"detail": "emit=%.2f->%.2f skyline_batches=%d/4 physics_bodies=%d" % [day_e, night_e, batches, physics_count],
	}


static func _test_phase14_merged_building_cache_and_isolation() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	BuildingMeshBuilder.clear_merged_caches()

	# Two distinct businesses sharing arch_style="retail" must share one cached merged ArrayMesh
	# while keeping independent per-business surface override materials!
	var def_a: BusinessDefinition = BusinessCatalog.get_definition("convenience_store")
	var def_b: BusinessDefinition = BusinessCatalog.get_definition("supermarket")
	var ha := Node3D.new()
	var hb := Node3D.new()
	BuildingMeshBuilder.build_building(ha, def_a, 5)
	BuildingMeshBuilder.build_building(hb, def_b, 5)

	var mi_a := ha.find_child("MergedBuildingMesh", true, false) as MeshInstance3D
	var mi_b := hb.find_child("MergedBuildingMesh", true, false) as MeshInstance3D
	var shared_mesh: bool = (mi_a != null and mi_b != null and mi_a.mesh == mi_b.mesh)
	var surf_count: int = mi_a.mesh.get_surface_count() if mi_a != null and mi_a.mesh != null else 999
	var mat_a := mi_a.get_surface_override_material(0) as StandardMaterial3D if mi_a != null else null
	var mat_b := mi_b.get_surface_override_material(0) as StandardMaterial3D if mi_b != null else null
	var isolated_mats: bool = (mat_a != null and mat_b != null and mat_a != mat_b and not mat_a.albedo_color.is_equal_approx(mat_b.albedo_color))

	ha.free()
	hb.free()
	var cache_entries: int = BuildingMeshBuilder._merged_bldg_cache.size()
	var ok: bool = (shared_mesh and surf_count >= 2 and surf_count <= 9 and isolated_mats and cache_entries >= 1)
	return {
		"name": "Phase 14 Merged Building Mesh Cache & Material Isolation",
		"ok": ok,
		"detail": "shared_mesh=%s surfaces=%d isolated_mats=%s cache_entries=%d" % [
			str(shared_mesh), surf_count, str(isolated_mats), cache_entries
		],
	}


static func _test_phase14_batched_world_and_quality_presets() -> Dictionary:
	AssetRegistry.force_procedural_fallback = false
	GameState.new_game(true)
	var orig_dens: int = AudioManager.env_density

	var cw := CityWorld.new()
	cw._setup_lighting_and_sky()
	cw._build_city_environment()
	cw._plots_root = Node3D.new()
	cw.add_child(cw._plots_root)
	cw._create_interactive_plots()
	cw._refresh_all_plot_visuals()

	# Verify MultiMesh batching of static environment & harbor/street geometry
	var required_mm: Array[String] = [
		"SeawallTrimMM", "AsphaltRoadsMM", "RoadStripsCyanMM", "RoadStripsMagentaMM",
		"CrosswalksCyanMM", "CrosswalksMagentaMM", "HarborCranesMM", "ShippingContainersMM",
	]
	var mm_found: int = 0
	for nname in required_mm:
		if cw.find_child(nname, true, false) is MultiMeshInstance3D:
			mm_found += 1

	# Verify all 48 plots share pad/frame meshes with shadows disabled
	var plots_opt_ok: int = 0
	for pid in cw._plot_visuals:
		var vis: Dictionary = cw._plot_visuals[pid]
		var pad := vis["pad"] as MeshInstance3D
		var frame := vis["frame"] as MeshInstance3D
		if pad != null and frame != null and pad.mesh == cw._plot_pad_mesh and frame.mesh == cw._plot_frame_mesh and pad.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and frame.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			plots_opt_ok += 1

	# Verify Low/Med/High presets meaningfully scale shadows, glow, and skyline visible instances
	AudioManager.env_density = 0
	cw._apply_quality_preset()
	var shadow_low: float = cw._sun_light.directional_shadow_max_distance
	var glow_low: bool = cw._env_node.environment.glow_enabled
	var sky_low: int = (cw._skyline_mms[0]["mm"] as MultiMesh).visible_instance_count if not cw._skyline_mms.is_empty() else 0

	AudioManager.env_density = 1
	cw._apply_quality_preset()
	var shadow_med: float = cw._sun_light.directional_shadow_max_distance
	var glow_med: bool = cw._env_node.environment.glow_enabled
	var sky_med: int = (cw._skyline_mms[0]["mm"] as MultiMesh).visible_instance_count if not cw._skyline_mms.is_empty() else 0

	AudioManager.env_density = 2
	cw._apply_quality_preset()
	var shadow_high: float = cw._sun_light.directional_shadow_max_distance
	var glow_high: bool = cw._env_node.environment.glow_enabled
	var sky_high: int = (cw._skyline_mms[0]["mm"] as MultiMesh).visible_instance_count if not cw._skyline_mms.is_empty() else 0

	cw.free()
	AudioManager.env_density = orig_dens

	var ok: bool = (
		mm_found == required_mm.size()
		and plots_opt_ok == 48
		and shadow_low < shadow_med and shadow_med < shadow_high
		and (not glow_low) and glow_med and glow_high
		and sky_low < sky_med and sky_med < sky_high
	)
	return {
		"name": "Phase 14 Batched Environment, Plot Grid & Quality Preset Scaling",
		"ok": ok,
		"detail": "mm=%d/%d plots=%d/48 shadow=%.0f/%.0f/%.0f glow=%s/%s/%s sky=%d/%d/%d" % [
			mm_found, required_mm.size(), plots_opt_ok,
			shadow_low, shadow_med, shadow_high,
			str(glow_low), str(glow_med), str(glow_high),
			sky_low, sky_med, sky_high
		],
	}


static func _test_phase14_economy_determinism_and_settings_roundtrip() -> Dictionary:
	var orig_dens: int = AudioManager.env_density
	var orig_dn: bool = AudioManager.day_night_enabled
	var orig_vfx: bool = AudioManager.vfx_enabled

	# Run identical seeded 48-hour empire simulation on Low (day/night OFF) vs High (day/night ON)
	var runs: Array[Dictionary] = []
	for cfg in [{"dens": 0, "dn": false}, {"dens": 2, "dn": true}]:
		seed(202614)
		AudioManager.env_density = int(cfg["dens"])
		AudioManager.day_night_enabled = bool(cfg["dn"])
		GameState.new_game(true)
		GameState.current_stage = 4
		GameState.add_cash(250_000.0, false)
		GameState.unlock_district("harbor_industrial")
		GameState.purchase_plot("harbor_industrial_0_0")
		GameState.purchase_plot("harbor_industrial_1_0")
		GameState.purchase_plot("neon_quarter_1_0")
		GameState.construct_building("neon_quarter_0_0", "convenience_store")
		GameState.construct_building("neon_quarter_1_0", "residential_tower")
		GameState.construct_building("harbor_industrial_0_0", "warehouse")
		GameState.construct_building("harbor_industrial_1_0", "farm")
		for pid in ["neon_quarter_0_0", "neon_quarter_1_0", "harbor_industrial_0_0", "harbor_industrial_1_0"]:
			GameState.quick_hire_for_plot(pid)
			GameState.quick_hire_for_plot(pid)
		GameState.upgrade_building("neon_quarter_0_0")
		ProgressionManager.unlock_research("lean_ops")
		EconomyManager.debug_simulate_hours(48)
		runs.append({
			"cash": GameState.cash,
			"rev": GameState.lifetime_revenue,
			"rp": GameState.research_points,
			"days": GameState.daily_history.size(),
			"val": GameState.get_total_valuation(),
		})

	# Settings round-trip check across all visual/performance toggles
	AudioManager.env_density = 0
	AudioManager.day_night_enabled = false
	AudioManager.vfx_enabled = false
	AudioManager.save_settings()
	AudioManager.env_density = 2
	AudioManager.day_night_enabled = true
	AudioManager.vfx_enabled = true
	AudioManager.load_settings()
	var settings_ok: bool = (AudioManager.env_density == 0 and not AudioManager.day_night_enabled and not AudioManager.vfx_enabled)

	# Restore settings cleanly
	AudioManager.env_density = orig_dens
	AudioManager.day_night_enabled = orig_dn
	AudioManager.vfx_enabled = orig_vfx
	AudioManager.save_settings()

	var r0: Dictionary = runs[0]
	var r1: Dictionary = runs[1]
	var det_ok: bool = (
		is_equal_approx(float(r0["cash"]), float(r1["cash"]))
		and is_equal_approx(float(r0["rev"]), float(r1["rev"]))
		and is_equal_approx(float(r0["rp"]), float(r1["rp"]))
		and int(r0["days"]) == 2 and int(r1["days"]) == 2
		and is_equal_approx(float(r0["val"]), float(r1["val"]))
	)
	var ok: bool = det_ok and settings_ok
	return {
		"name": "Phase 14 Economy Determinism Across Quality Presets & Settings",
		"ok": ok,
		"detail": "det_match=%s cash=%.0f rev=%.0f days=%d settings_rt=%s" % [
			str(det_ok), float(r0["cash"]), float(r0["rev"]), int(r0["days"]), str(settings_ok)
		],
	}


static func _test_phase15_business_ops_pricing_and_health() -> Dictionary:
	GameState.new_game(true)
	GameState.current_stage = 4
	GameState.add_cash(150_000.0, false)
	GameState.unlock_district("harbor_industrial")
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.construct_building("harbor_industrial_0_0", "warehouse")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")

	var fin_open: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var open_rev: float = float(fin_open["daily_revenue"])
	var open_maint: float = float(fin_open["maintenance"])
	var cf_open: Dictionary = EconomyManager.compute_city_factors()
	var log_open: float = float(cf_open["logistics_bonus"])

	# Pause both shop and warehouse: shop revenue=0, stock=0, maint=35%; paused warehouse gives 0 logistics!
	var p1: bool = GameState.set_building_open("neon_quarter_0_0", false)
	var p2: bool = GameState.set_building_open("harbor_industrial_0_0", false)
	var fin_paused: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var cf_paused: Dictionary = EconomyManager.compute_city_factors()
	var paused_ok: bool = (
		p1 and p2
		and is_equal_approx(float(fin_paused["daily_revenue"]), 0.0)
		and is_equal_approx(float(fin_paused["resource_cost"]), 0.0)
		and absf(float(fin_paused["maintenance"]) - open_maint * EconomyConfig.PAUSED_MAINTENANCE_MULT) < 1.0
		and str(fin_paused["status"]) == "Paused"
		and is_equal_approx(float(cf_paused["logistics_bonus"]), 0.0)
	)

	# Resume & verify Budget vs Standard vs Premium pricing demand/margin behavior + health diagnostics
	GameState.set_building_open("neon_quarter_0_0", true)
	GameState.set_building_open("harbor_industrial_0_0", true)
	GameState.set_building_pricing("neon_quarter_0_0", 0)
	var fin_budget: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	GameState.set_building_pricing("neon_quarter_0_0", 1)
	var fin_std: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	GameState.set_building_pricing("neon_quarter_0_0", 2)
	var fin_prem: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")

	var pricing_ok: bool = (
		float(fin_budget["demand_factor"]) > float(fin_std["demand_factor"]) * 1.12
		and float(fin_prem["demand_factor"]) < float(fin_std["demand_factor"]) * 0.90
		and int(fin_std["health_score"]) >= 50
		and not str(fin_std["diagnosis"]).is_empty()
		and log_open > 0.05
		and open_rev > 500.0
	)
	return {
		"name": "Phase 15 Business Open/Pause, Pricing Strategy & Health Diagnostics",
		"ok": paused_ok and pricing_ok,
		"detail": "paused=%s log=%.2f->%.2f dem=%.2f/%.2f/%.2f health=%d" % [
			str(paused_ok), log_open, float(cf_paused["logistics_bonus"]),
			float(fin_budget["demand_factor"]), float(fin_std["demand_factor"]), float(fin_prem["demand_factor"]),
			int(fin_std["health_score"])
		],
	}


static func _test_phase15_employee_roles_and_assignment_guards() -> Dictionary:
	GameState.new_game(true)
	GameState.add_cash(30_000.0, false)
	GameState.purchase_plot("neon_quarter_1_0")
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.construct_building("neon_quarter_1_0", "coffee_shop")

	# Inject two deterministic skill-1 employees: one Retail specialist, one Tech off-role
	GameState.employees = [
		{"id": "emp_t1", "name": "Spec Retail", "role": "Retail Associate", "skill": 1, "salary": 100.0, "productivity": 1.0, "assigned_plot_id": "neon_quarter_0_0"},
		{"id": "emp_t2", "name": "Off Tech", "role": "Systems Engineer", "skill": 1, "salary": 100.0, "productivity": 1.0, "assigned_plot_id": ""},
		{"id": "emp_t3", "name": "Shift Lead", "role": "Shift Manager", "skill": 1, "salary": 100.0, "productivity": 1.0, "assigned_plot_id": ""},
	]

	var fin_matched: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var eff_matched: float = float(fin_matched["staff_efficiency"])
	var rmatch_cnt: int = int(fin_matched["role_match_count"])

	# Invalid plot assignment & duplicate self-assignment must fail safely
	var bad_plot: bool = GameState.assign_employee("emp_t2", "nonexistent_plot_9_9")
	var dup_assign: bool = GameState.assign_employee("emp_t1", "neon_quarter_0_0")
	# Swap Retail Associate out and Systems Engineer in -> lower efficiency on Retail shop
	var un_ok: bool = GameState.assign_employee("emp_t1", "")
	var sw_ok: bool = GameState.assign_employee("emp_t2", "neon_quarter_0_0")
	var fin_off: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var eff_off: float = float(fin_off["staff_efficiency"])
	# Shift Manager grants +8% universal bonus on Food shop
	var mgr_ok: bool = GameState.assign_employee("emp_t3", "neon_quarter_1_0")
	var mgr_bonus: float = GameState.get_role_match_bonus(GameState.employees[2], "Food")

	var ok: bool = (
		not bad_plot and not dup_assign and un_ok and sw_ok and mgr_ok
		and rmatch_cnt == 1
		and eff_matched > eff_off + 0.04
		and is_equal_approx(mgr_bonus, EconomyConfig.SHIFT_MANAGER_BONUS)
		and GameState.get_employees_for_plot("neon_quarter_0_0").size() == 1
		and GameState.get_unassigned_employees().size() == 1
	)
	return {
		"name": "Phase 15 Employee Role Specialization & Assignment Guards",
		"ok": ok,
		"detail": "eff_match=%.2f eff_off=%.2f mgr_bonus=%.2f bad_plot=%s dup=%s" % [
			eff_matched, eff_off, mgr_bonus, str(bad_plot), str(dup_assign)
		],
	}


static func _test_phase15_demand_saturation_and_district_gates() -> Dictionary:
	GameState.new_game(true)
	GameState.add_cash(120_000.0, false)
	# Stage 1 must block Harbor Industrial even with plenty of cash!
	var stage1_gate: bool = GameState.unlock_district("harbor_industrial")
	GameState.current_stage = 2
	var stage2_unlock: bool = GameState.unlock_district("harbor_industrial")

	# Place 4 identical convenience_stores in Neon Quarter -> saturation penalty must ramp (0% -> -12%)
	var nq_plots: Array[String] = ["neon_quarter_0_0", "neon_quarter_1_0", "neon_quarter_2_0", "neon_quarter_3_0"]
	for i in range(nq_plots.size()):
		if i > 0:
			GameState.purchase_plot(nq_plots[i])
		GameState.construct_building(nq_plots[i], "convenience_store")
	var fin_sat: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var sat_pen_nq: float = float(fin_sat["saturation_penalty"])

	# Same business type in Harbor Industrial has 0% local saturation!
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.construct_building("harbor_industrial_0_0", "convenience_store")
	var fin_harbor: Dictionary = EconomyManager.calculate_building_financials("harbor_industrial_0_0")
	var sat_pen_harbor: float = float(fin_harbor["saturation_penalty"])
	var dsum: Dictionary = GameState.get_district_summary("neon_quarter")

	var ok: bool = (
		not stage1_gate
		and stage2_unlock
		and is_equal_approx(sat_pen_nq, 0.12)
		and is_equal_approx(sat_pen_harbor, 0.0)
		and int(dsum["occupied_plots"]) == 4
		and int(dsum["total_plots"]) == 12
	)
	return {
		"name": "Phase 15 District Stage Gates & Local Market Saturation",
		"ok": ok,
		"detail": "stg1_blocked=%s stg2_ok=%s sat_nq=%.2f sat_harbor=%.2f nq_occ=%d/12" % [
			str(not stage1_gate), str(stage2_unlock), sat_pen_nq, sat_pen_harbor, int(dsum["occupied_plots"])
		],
	}


static func _test_phase15_timed_research_lifecycle_and_cancel() -> Dictionary:
	GameState.new_game(true)
	GameState.add_cash(20_000.0, false)
	var st_locked: String = ProgressionManager.get_research_state("hr_academy")
	var st_avail: String = ProgressionManager.get_research_state("lean_ops")
	var cash_before: float = GameState.cash
	var rp_before: float = GameState.research_points

	# Start -> verify in_progress -> reject concurrent 2nd start -> cancel with 75% cash / 100% RP refund
	var started1: bool = ProgressionManager.start_research("lean_ops")
	var st_prog: String = ProgressionManager.get_research_state("lean_ops")
	var concurrent_ok: bool = ProgressionManager.start_research("holo_billboards")
	var cancelled: bool = ProgressionManager.cancel_active_research()
	var cash_after_cancel: float = GameState.cash
	var rp_after_cancel: float = GameState.research_points
	var expected_cash_cancel: float = cash_before - 4500.0 + round(4500.0 * EconomyConfig.RESEARCH_CANCEL_CASH_REFUND)

	# Restart & complete strictly via simulation clock (12 simulated hours)
	var started2: bool = ProgressionManager.start_research("lean_ops")
	EconomyManager.debug_simulate_hours(12)
	var st_done: String = ProgressionManager.get_research_state("lean_ops")
	var st_child_avail: String = ProgressionManager.get_research_state("hr_academy")
	var dup_unlock: bool = ProgressionManager.unlock_research("lean_ops")

	var ok: bool = (
		st_locked == "locked" and st_avail == "available"
		and started1 and st_prog == "in_progress" and not concurrent_ok
		and cancelled and is_equal_approx(cash_after_cancel, expected_cash_cancel) and is_equal_approx(rp_after_cancel, rp_before)
		and started2 and st_done == "completed" and st_child_avail == "available"
		and GameState.active_research.is_empty()
		and not dup_unlock
		and GameState.unlocked_research.count("lean_ops") == 1
	)
	return {
		"name": "Phase 15 Simulation-Clock Research Lifecycle & Cancellation",
		"ok": ok,
		"detail": "states=%s/%s/%s/%s cancel_refund=%s dup=%s" % [
			st_locked, st_avail, st_prog, st_done, str(is_equal_approx(cash_after_cancel, expected_cash_cancel)), str(dup_unlock)
		],
	}


static func _test_phase15_rivals_determinism_pressure_and_buyout() -> Dictionary:
	# Verify 100% deterministic rival valuation growth across two fresh 30-day runs
	var vals_run1: Array[float] = []
	var vals_run2: Array[float] = []
	for run_idx in range(2):
		GameState.new_game(true)
		for d in range(30):
			ProgressionManager.on_new_day(d + 2, {"revenue": 4000.0})
		for rv in GameState.rivals:
			if run_idx == 0:
				vals_run1.append(float(rv["valuation"]))
			else:
				vals_run2.append(float(rv["valuation"]))

	var det_match: bool = (vals_run1.size() == 4 and vals_run1 == vals_run2)

	# Verify active Retail rival exerts bounded pressure & buyout eliminates pressure + boosts revenue
	GameState.new_game(true)
	GameState.add_cash(200_000.0, false)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	var fin_pre: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var pre_press: float = float(fin_pre["rival_pressure"])
	var pre_rev: float = float(fin_pre["daily_revenue"])

	var bought: bool = ProgressionManager.buyout_rival("apex_retail")
	var dup_buy: bool = ProgressionManager.buyout_rival("apex_retail")
	var fin_post: Dictionary = EconomyManager.calculate_building_financials("neon_quarter_0_0")
	var post_press: float = float(fin_post["rival_pressure"])
	var post_rev: float = float(fin_post["daily_revenue"])

	var ok: bool = (
		det_match
		and pre_press >= EconomyConfig.RIVAL_MIN_PRESSURE and pre_press <= 0.10
		and bought and not dup_buy
		and is_equal_approx(post_press, 0.0)
		and post_rev > pre_rev * 1.15
	)
	return {
		"name": "Phase 15 Deterministic Rivals, Competitive Pressure & Buyout",
		"ok": ok,
		"detail": "det=%s rivals=%d press=%.3f->%.3f rev=%.0f->%.0f" % [
			str(det_match), vals_run1.size(), pre_press, post_press, pre_rev, post_rev
		],
	}


static func _test_phase15_multicriteria_stage_and_objectives() -> Dictionary:
	GameState.new_game(true)
	GameState.add_cash(80_000.0, false)
	GameState.purchase_plot("neon_quarter_1_0")
	# 2 unstaffed losing shops + $80k cash must NOT promote to Stage 2 (requires >=1 profitable business!)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.construct_building("neon_quarter_1_0", "coffee_shop")
	EconomyManager.recalculate_snapshot()
	ProgressionManager.evaluate_all()
	var st_before_profit: int = GameState.current_stage

	# Staff convenience store -> becomes profitable -> promotes to Stage 2!
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	EconomyManager.recalculate_snapshot()
	ProgressionManager.evaluate_all()
	var st_after_profit: int = GameState.current_stage

	# Verify new diversity & logistics objectives + duplicate claim guard
	GameState.current_stage = 3
	GameState.add_cash(200_000.0, false)
	GameState.unlock_district("harbor_industrial")
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.construct_building("harbor_industrial_0_0", "warehouse")
	ProgressionManager.evaluate_all()
	var div_done: bool = GameState.completed_objectives.has("obj_diversify_3")
	var log_done: bool = GameState.completed_objectives.has("obj_logistics_chain")
	var claim1: bool = ProgressionManager.claim_objective("obj_diversify_3")
	var claim2: bool = ProgressionManager.claim_objective("obj_diversify_3")

	var ok: bool = (
		st_before_profit == 1 and st_after_profit == 2
		and div_done and log_done
		and claim1 and not claim2
		and not GameState.progression_history.is_empty()
	)
	return {
		"name": "Phase 15 Multi-Criteria Stage Progression & Strategic Objectives",
		"ok": ok,
		"detail": "stage=%d->%d div=%s log=%s claim=%s/%s history=%d" % [
			st_before_profit, st_after_profit, str(div_done), str(log_done), str(claim1), str(claim2), GameState.progression_history.size()
		],
	}


static func _test_phase15_save_v2_and_v1_migration_integrity() -> Dictionary:
	# 1. Full Phase 15 v2 Save & Reload round-trip (paused shop, Premium pricing, active research, rival buyout, history)
	GameState.new_game(true)
	GameState.add_cash(250_000.0, false)
	GameState.purchase_plot("neon_quarter_1_0")
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.construct_building("neon_quarter_1_0", "coffee_shop")
	GameState.set_building_open("neon_quarter_0_0", false)
	GameState.set_building_pricing("neon_quarter_1_0", 2)
	ProgressionManager.start_research("lean_ops")
	EconomyManager.debug_simulate_hours(5)
	ProgressionManager.buyout_rival("apex_retail")

	var p_v2: String = "user://saves/qa_p15_v2.json"
	var saved_v2: bool = SaveManager.save_game(p_v2, true)
	var exp_ar_hours: float = float(GameState.active_research.get("hours_done", -1.0))
	var exp_hist: int = GameState.progression_history.size()

	GameState.new_game(true)
	var loaded_v2: bool = SaveManager.load_game(p_v2)
	var v2_ok: bool = (
		saved_v2 and loaded_v2
		and not bool(GameState.buildings["neon_quarter_0_0"]["is_open"])
		and int(GameState.buildings["neon_quarter_1_0"]["pricing_tier"]) == 2
		and str(GameState.active_research.get("id", "")) == "lean_ops"
		and is_equal_approx(float(GameState.active_research.get("hours_done", -1.0)), exp_ar_hours)
		and GameState.progression_history.size() == exp_hist
		and bool(GameState.rivals[0]["acquired"])
	)

	# 2. Legacy Phase 14 v1 save compatibility (non-destructive migration)
	var p_v1: String = "user://saves/qa_p15_v1_legacy.json"
	var v1_payload: Dictionary = {
		"version": 1,
		"game": "NEON NEXUS: BILLIONAIRE CITY",
		"saved_at": "2026-12-08T10:00:00",
		"state": {
			"cash": 42500.0,
			"day": 7,
			"hour": 14.0,
			"current_stage": 2,
			"research_points": 35.0,
			"unlocked_districts": ["neon_quarter"],
			"owned_plot_ids": ["neon_quarter_0_0"],
			"buildings": [{"plot_id": "neon_quarter_0_0", "business_id": "convenience_store", "level": 2}],
			"employees": [{"id": "emp_1", "name": "Maya Chen", "role": "Retail Associate", "skill": 2, "salary": 120.0, "productivity": 1.16, "assigned_plot_id": "neon_quarter_0_0"}],
			"unlocked_research": ["lean_ops", "lean_ops", "invalid_tech_id"],
			"rivals": [{"id": "apex_retail", "name": "Apex Retail Group", "sector": "Retail", "valuation": 98000.0, "acquired": false}],
		},
	}
	var f1 := FileAccess.open(p_v1, FileAccess.WRITE)
	f1.store_string(JSON.stringify(v1_payload))
	f1.close()
	var loaded_v1: bool = SaveManager.load_game(p_v1)
	var v1_raw_after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p_v1))
	var v1_ok: bool = (
		loaded_v1
		and int(v1_raw_after.get("version", 0)) == 1 # Disk file untouched!
		and GameState.day == 7
		and is_equal_approx(GameState.cash, 42500.0)
		and bool(GameState.buildings["neon_quarter_0_0"]["is_open"])
		and int(GameState.buildings["neon_quarter_0_0"]["pricing_tier"]) == 1
		and GameState.unlocked_research == ["lean_ops"] # Deduplicated & invalid ID dropped!
		and GameState.rivals.size() == 4
		and is_equal_approx(float(GameState.rivals[0]["valuation"]), 98000.0)
	)

	# 3. Corrupted save must fail safely WITHOUT wiping live GameState (day=7, cash=42500)!
	var p_bad: String = "user://saves/qa_p15_corrupt.json"
	var fb := FileAccess.open(p_bad, FileAccess.WRITE)
	fb.store_string('{"version": 2, "state": {"cash": "NOT_A_NUMBER", "day": 1}}')
	fb.close()
	var bad_loaded: bool = SaveManager.load_game(p_bad)
	var preserved_live: bool = (not bad_loaded and GameState.day == 7 and is_equal_approx(GameState.cash, 42500.0))

	DirAccess.remove_absolute(p_v2)
	DirAccess.remove_absolute(p_v1)
	DirAccess.remove_absolute(p_bad)

	return {
		"name": "Phase 15 Save v2 Persistence, v1 Migration & Corruption Guard",
		"ok": v2_ok and v1_ok and preserved_live,
		"detail": "v2=%s v1_mig=%s corrupt_preserved=%s" % [str(v2_ok), str(v1_ok), str(preserved_live)],
	}


static func _test_phase15_long_run_economy_bounds_30_days() -> Dictionary:
	var orig_autosave: bool = AudioManager.autosave_enabled
	AudioManager.autosave_enabled = false
	var results_cash: Array[float] = []
	var all_finite: bool = true
	var bounds_ok: bool = true
	for _run in range(2):
		seed(202615)
		GameState.new_game(true)
		GameState.current_stage = 3
		GameState.add_cash(120_000.0, false)
		GameState.unlock_district("harbor_industrial")
		GameState.purchase_plot("harbor_industrial_0_0")
		GameState.purchase_plot("neon_quarter_1_0")
		GameState.construct_building("neon_quarter_0_0", "convenience_store")
		GameState.construct_building("neon_quarter_1_0", "coffee_shop")
		GameState.construct_building("harbor_industrial_0_0", "warehouse")
		for pid in ["neon_quarter_0_0", "neon_quarter_1_0", "harbor_industrial_0_0"]:
			GameState.quick_hire_for_plot(pid)
			GameState.quick_hire_for_plot(pid)
		ProgressionManager.start_research("lean_ops")
		# Run 30 full simulated days (720 hours!)
		EconomyManager.debug_simulate_hours(720)
		var snap: Dictionary = EconomyManager.recalculate_snapshot()
		if is_nan(GameState.cash) or is_inf(GameState.cash) or is_nan(float(snap["revenue"])) or is_nan(float(snap["net_profit"])):
			all_finite = false
		var cf: Dictionary = snap["city_factors"]
		if float(cf["demand_mult"]) > EconomyConfig.DEMAND_MAX + 0.001 or float(cf["demand_mult"]) < EconomyConfig.DEMAND_MIN - 0.001:
			bounds_ok = false
		if not GameState.has_research("lean_ops") or GameState.day != 31:
			bounds_ok = false
		results_cash.append(GameState.cash)
	AudioManager.autosave_enabled = orig_autosave

	var det_ok: bool = (results_cash.size() == 2 and is_equal_approx(results_cash[0], results_cash[1]) and results_cash[0] > 0.0)
	return {
		"name": "Phase 15 30-Day (720h) Long-Run Economy Determinism & Bounds",
		"ok": all_finite and bounds_ok and det_ok,
		"detail": "day31_cash=%.0f det=%s finite=%s bounds=%s" % [results_cash[0], str(det_ok), str(all_finite), str(bounds_ok)],
	}


static func _test_phase15_platform_manager_capabilities() -> Dictionary:
	PlatformManager.clear_test_overrides()
	PlatformManager.set_test_override(PlatformManager.PlatformOverride.DESKTOP_WINDOWS, 0)
	var desk_ok: bool = (
		PlatformManager.is_windows()
		and not PlatformManager.is_android()
		and not PlatformManager.is_mobile()
		and not PlatformManager.has_touchscreen()
		and is_equal_approx(PlatformManager.get_min_touch_target(), 32.0)
	)

	PlatformManager.set_test_override(PlatformManager.PlatformOverride.MOBILE_ANDROID, 1)
	PlatformManager.simulated_safe_insets = {"left": 12.0, "top": 28.0, "right": 12.0, "bottom": 20.0}
	var ins: Dictionary = PlatformManager.get_safe_insets()
	var mob_ok: bool = (
		PlatformManager.is_android()
		and PlatformManager.is_mobile()
		and PlatformManager.has_touchscreen()
		and PlatformManager.is_touch_ui_mode()
		and is_equal_approx(PlatformManager.get_min_touch_target(), 46.0)
		and is_equal_approx(float(ins.get("top", 0.0)), 28.0)
	)
	var diag: Dictionary = PlatformManager.get_diagnostics()
	PlatformManager.clear_test_overrides()

	var ok: bool = desk_ok and mob_ok and str(diag.get("profile", "")) == "android"
	return {
		"name": "Consolidated Phase 15 PlatformManager Capabilities & Safe Insets",
		"ok": ok,
		"detail": "desk=%s mob=%s profile=%s min_touch=%.0f" % [str(desk_ok), str(mob_ok), str(diag.get("profile", "")), float(diag.get("min_touch_target", 0.0))],
	}


static func _test_phase15_touch_camera_pan_pinch_and_bounds() -> Dictionary:
	var cam := CityCamera.new()
	cam._ready()
	var start_pos: Vector3 = cam.get_target_pos()
	var start_zoom: float = cam.get_target_zoom()

	# 1. Small finger jitter (< 12px deadzone) must NOT trigger pan gesture
	var t0_down := InputEventScreenTouch.new()
	t0_down.index = 0
	t0_down.pressed = true
	t0_down.position = Vector2(300.0, 400.0)
	cam.handle_touch_event(t0_down)

	var jitter := InputEventScreenDrag.new()
	jitter.index = 0
	jitter.position = Vector2(304.0, 403.0)
	jitter.relative = Vector2(4.0, 3.0)
	cam.handle_touch_event(jitter)
	var deadzone_ok: bool = (not cam.is_touch_gesture_active() and cam.get_target_pos().is_equal_approx(start_pos))

	# 2. Deliberate 1-finger drag (> 12px) pans camera cleanly
	var pan_drag := InputEventScreenDrag.new()
	pan_drag.index = 0
	pan_drag.position = Vector2(420.0, 460.0)
	pan_drag.relative = Vector2(116.0, 57.0)
	cam.handle_touch_event(pan_drag)
	var pan_pos: Vector3 = cam.get_target_pos()
	var pan_moved: bool = (cam.is_touch_gesture_active() and pan_pos.distance_to(start_pos) > 1.0)

	# 3. Massive pan clamps strictly within city bounds
	var big_drag := InputEventScreenDrag.new()
	big_drag.index = 0
	big_drag.position = Vector2(5000.0, 5000.0)
	big_drag.relative = Vector2(5000.0, 5000.0)
	cam.handle_touch_event(big_drag)
	var clamped_ok: bool = (absf(cam.get_target_pos().x) <= cam.bounds_x + 0.01 and absf(cam.get_target_pos().z) <= cam.bounds_z + 0.01)

	# 4. Second finger enters pinch -> spread zooms IN, pinch zooms OUT, strictly bounded
	var t1_down := InputEventScreenTouch.new()
	t1_down.index = 1
	t1_down.pressed = true
	t1_down.position = Vector2(5100.0, 5000.0)
	cam.handle_touch_event(t1_down)

	var spread := InputEventScreenDrag.new()
	spread.index = 1
	spread.position = Vector2(5280.0, 5000.0)
	spread.relative = Vector2(180.0, 0.0)
	cam.handle_touch_event(spread)
	var zoom_in_val: float = cam.get_target_zoom()

	var pinch := InputEventScreenDrag.new()
	pinch.index = 1
	pinch.position = Vector2(5020.0, 5000.0)
	pinch.relative = Vector2(-260.0, 0.0)
	cam.handle_touch_event(pinch)
	var zoom_out_val: float = cam.get_target_zoom()

	# Lift both fingers -> recent gesture guard stays active briefly to prevent false world tap
	var t1_up := InputEventScreenTouch.new()
	t1_up.index = 1
	t1_up.pressed = false
	cam.handle_touch_event(t1_up)
	var t0_up := InputEventScreenTouch.new()
	t0_up.index = 0
	t0_up.pressed = false
	cam.handle_touch_event(t0_up)
	var guard_ok: bool = (not cam.is_touch_gesture_active() and cam.was_recent_gesture(500))

	var zoom_ok: bool = (
		zoom_in_val < start_zoom
		and zoom_out_val > zoom_in_val
		and zoom_in_val >= cam.min_zoom - 0.01
		and zoom_out_val <= cam.max_zoom + 0.01
	)
	cam.free()

	var ok: bool = deadzone_ok and pan_moved and clamped_ok and zoom_ok and guard_ok
	return {
		"name": "Consolidated Phase 15 Touch Camera Pan, Pinch Zoom & Gesture Guard",
		"ok": ok,
		"detail": "deadzone=%s pan=%s clamp=%s zoom=%.1f->%.1f->%.1f guard=%s" % [
			str(deadzone_ok), str(pan_moved), str(clamped_ok), start_zoom, zoom_in_val, zoom_out_val, str(guard_ok)
		],
	}


static func _test_phase15_touch_selection_and_placement_confirm() -> Dictionary:
	GameState.new_game(true)
	var cw := CityWorld.new()
	cw._setup_lighting_and_sky()
	cw._plots_root = Node3D.new()
	cw.add_child(cw._plots_root)
	cw._buildings_root = Node3D.new()
	cw.add_child(cw._buildings_root)
	cw._fx_root = Node3D.new()
	cw.add_child(cw._fx_root)
	cw._ghost_root = Node3D.new()
	cw.add_child(cw._ghost_root)
	cw._create_interactive_plots()
	cw._connect_signals()

	# 1. Tap selects plot; tap empty space deselects
	cw.handle_world_tap(Vector2.ZERO, "neon_quarter_0_0")
	var sel_ok: bool = (GameState.selected_plot_id == "neon_quarter_0_0")
	cw.handle_world_tap(Vector2.ZERO, "")
	var desel_ok: bool = GameState.selected_plot_id.is_empty()

	# 2. Enter placement mode -> tapping owned plot previews ghost WITHOUT spending cash yet
	var cash_before: float = GameState.cash
	GameState.set_placement_mode("coffee_shop")
	cw.handle_world_tap(Vector2.ZERO, "neon_quarter_0_0")
	var preview_ok: bool = (
		cw.get_pending_placement_plot() == "neon_quarter_0_0"
		and not GameState.buildings.has("neon_quarter_0_0")
		and is_equal_approx(GameState.cash, cash_before)
	)

	# 3. Tap unowned plot -> switches preview to invalid plot without spending cash
	cw.handle_world_tap(Vector2.ZERO, "neon_quarter_1_0")
	var invalid_confirm: bool = cw.confirm_pending_placement()
	var invalid_guard_ok: bool = (not invalid_confirm and is_equal_approx(GameState.cash, cash_before))

	# 4. Preview valid owned plot again and confirm -> builds once and clears placement mode
	cw.handle_world_tap(Vector2.ZERO, "neon_quarter_0_0")
	var confirmed: bool = cw.confirm_pending_placement()
	var built_ok: bool = (
		confirmed
		and GameState.buildings.has("neon_quarter_0_0")
		and GameState.placement_business_id.is_empty()
		and GameState.cash < cash_before
	)

	# 5. Immediate duplicate confirm within anti-double-tap window must be rejected
	var dup_confirm: bool = cw.confirm_pending_placement()

	cw.free()
	var ok: bool = sel_ok and desel_ok and preview_ok and invalid_guard_ok and built_ok and (not dup_confirm)
	return {
		"name": "Consolidated Phase 15 Touch Selection, Placement Preview & Confirm Guard",
		"ok": ok,
		"detail": "sel=%s desel=%s preview=%s invalid_blocked=%s built=%s dup_blocked=%s" % [
			str(sel_ok), str(desel_ok), str(preview_ok), str(invalid_guard_ok), str(built_ok), str(not dup_confirm)
		],
	}


static func _test_phase15_android_lifecycle_pause_resume_and_tick_guard() -> Dictionary:
	GameState.new_game(true)
	GameState.session_active = true
	GameState.construct_building("neon_quarter_0_0", "coffee_shop")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.set_sim_speed(2)
	var pre_cash: float = GameState.cash
	var pre_hour: float = GameState.hour

	# Simulate Android pause lifecycle -> EconomyManager must NOT tick while paused
	PlatformManager.simulate_lifecycle_pause()
	var paused_state: bool = PlatformManager.is_app_paused()
	EconomyManager._process(600.0)
	var no_bg_tick: bool = (is_equal_approx(GameState.hour, pre_hour) and is_equal_approx(GameState.cash, pre_cash))

	# Atomic lifecycle backup writes clean autosave
	var backup_ok: bool = SaveManager.save_lifecycle_backup() and SaveManager.has_autosave()

	# Simulate Android resume + huge OS wakeup delta spike -> delta clamp prevents unearned offline days
	PlatformManager.simulate_lifecycle_resume()
	var resumed_state: bool = not PlatformManager.is_app_paused()
	var day_before_spike: int = GameState.day
	var hour_before_spike: float = GameState.hour
	EconomyManager._process(60.0)
	var hour_delta_after_spike: float = GameState.hour - hour_before_spike
	var spike_clamped: bool = (GameState.day == day_before_spike and hour_delta_after_spike >= 0.0 and hour_delta_after_spike < 0.5)

	var ok: bool = paused_state and no_bg_tick and backup_ok and resumed_state and spike_clamped
	return {
		"name": "Consolidated Phase 15 Android Lifecycle Pause/Resume & Tick Clamp",
		"ok": ok,
		"detail": "paused=%s no_bg_tick=%s backup=%s resumed=%s spike_dh=%.3f" % [
			str(paused_state), str(no_bg_tick), str(backup_ok), str(resumed_state), hour_delta_after_spike
		],
	}


static func _test_phase15_atomic_save_cross_platform_parity() -> Dictionary:
	var p_cross: String = "user://saves/qa_p15_cross_platform.json"
	var p_tmp: String = p_cross + ".tmp"

	# Save under Desktop Windows profile
	PlatformManager.set_test_override(PlatformManager.PlatformOverride.DESKTOP_WINDOWS, 0)
	GameState.new_game(true)
	GameState.construct_building("neon_quarter_0_0", "coffee_shop")
	GameState.set_building_pricing("neon_quarter_0_0", 2)
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	EconomyManager.debug_simulate_hours(12)
	var expected_cash: float = GameState.cash
	var expected_day: int = GameState.day
	var saved_ok: bool = SaveManager.save_game(p_cross, true)
	var no_leftover_tmp: bool = not FileAccess.file_exists(p_tmp)

	# Simulate interrupted temp file left over before load -> target save remains valid!
	var f_tmp := FileAccess.open(p_tmp, FileAccess.WRITE)
	f_tmp.store_string("{TRUNCATED_WRITE")
	f_tmp.close()

	# Load same v2 save under Android Mobile profile
	PlatformManager.set_test_override(PlatformManager.PlatformOverride.MOBILE_ANDROID, 1)
	GameState.new_game(true)
	var loaded_android_ok: bool = SaveManager.load_game(p_cross)
	var parity_ok: bool = (
		loaded_android_ok
		and is_equal_approx(GameState.cash, expected_cash)
		and GameState.day == expected_day
		and GameState.buildings.has("neon_quarter_0_0")
		and int(GameState.buildings["neon_quarter_0_0"]["pricing_tier"]) == 2
	)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(p_cross))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p_tmp))
	PlatformManager.clear_test_overrides()

	var ok: bool = saved_ok and no_leftover_tmp and parity_ok
	return {
		"name": "Consolidated Phase 15 Atomic Save v2 Cross-Platform Parity",
		"ok": ok,
		"detail": "atomic_saved=%s no_tmp=%s pc_to_android_parity=%s" % [str(saved_ok), str(no_leftover_tmp), str(parity_ok)],
	}


static func _test_phase15_mobile_presets_and_economy_parity() -> Dictionary:
	var orig_dens: int = AudioManager.env_density
	GameState.new_game(true)

	var cw := CityWorld.new()
	cw._setup_lighting_and_sky()
	cw._build_city_environment()
	cw.living_sim = LivingCitySim.new()
	cw.add_child(cw.living_sim)
	cw.living_sim.setup(false)

	# Measure Desktop Medium vs Mobile Low / Medium / High
	PlatformManager.set_test_override(PlatformManager.PlatformOverride.DESKTOP_WINDOWS, 0)
	AudioManager.env_density = 1
	cw._apply_quality_preset()
	cw.living_sim.refresh_from_city_state()
	var desk_med_shadow: float = cw._sun_light.directional_shadow_max_distance
	var desk_med_peds: int = int(cw.living_sim.get_active_stats()["pedestrians"])

	PlatformManager.set_test_override(PlatformManager.PlatformOverride.MOBILE_ANDROID, 1)
	AudioManager.env_density = 0
	cw._apply_quality_preset()
	cw.living_sim.refresh_from_city_state()
	var mob_low_shadow_en: bool = cw._sun_light.shadow_enabled
	var mob_low_glow: bool = cw._env_node.environment.glow_enabled
	var mob_low_peds: int = int(cw.living_sim.get_active_stats()["pedestrians"])

	AudioManager.env_density = 1
	cw._apply_quality_preset()
	cw.living_sim.refresh_from_city_state()
	var mob_med_shadow: float = cw._sun_light.directional_shadow_max_distance
	var mob_med_glow: bool = cw._env_node.environment.glow_enabled
	var mob_med_peds: int = int(cw.living_sim.get_active_stats()["pedestrians"])

	AudioManager.env_density = 2
	cw._apply_quality_preset()
	cw.living_sim.refresh_from_city_state()
	var mob_high_shadow: float = cw._sun_light.directional_shadow_max_distance
	var mob_high_glow: bool = cw._env_node.environment.glow_enabled

	cw.free()

	# Economy determinism parity: Desktop High vs Mobile Low must produce bit-for-bit identical results!
	var econ_runs: Array[Dictionary] = []
	for cfg in [
		{"mode": PlatformManager.PlatformOverride.DESKTOP_WINDOWS, "dens": 2},
		{"mode": PlatformManager.PlatformOverride.MOBILE_ANDROID, "dens": 0},
	]:
		seed(2026152)
		PlatformManager.set_test_override(int(cfg["mode"]), -1)
		AudioManager.env_density = int(cfg["dens"])
		GameState.new_game(true)
		GameState.construct_building("neon_quarter_0_0", "coffee_shop")
		GameState.quick_hire_for_plot("neon_quarter_0_0")
		GameState.quick_hire_for_plot("neon_quarter_0_0")
		EconomyManager.debug_simulate_hours(24)
		var snap: Dictionary = EconomyManager.recalculate_snapshot()
		econ_runs.append({"cash": GameState.cash, "rev": float(snap["revenue"])})

	PlatformManager.clear_test_overrides()
	AudioManager.env_density = orig_dens

	var preset_ok: bool = (
		not mob_low_shadow_en
		and not mob_low_glow
		and not mob_med_glow
		and mob_high_glow
		and mob_med_shadow < desk_med_shadow
		and mob_med_shadow < mob_high_shadow
		and mob_low_peds < mob_med_peds
		and mob_med_peds < desk_med_peds
	)
	var econ_ok: bool = (
		is_equal_approx(float(econ_runs[0]["cash"]), float(econ_runs[1]["cash"]))
		and is_equal_approx(float(econ_runs[0]["rev"]), float(econ_runs[1]["rev"]))
	)
	return {
		"name": "Consolidated Phase 15 Mobile Graphics Presets & Economy Determinism",
		"ok": preset_ok and econ_ok,
		"detail": "mob_shadow=off/%.0f/%.0f desk_med=%.0f peds=%d/%d/%d econ_parity=%s" % [
			mob_med_shadow, mob_high_shadow, desk_med_shadow, mob_low_peds, mob_med_peds, desk_med_peds, str(econ_ok)
		],
	}
