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
