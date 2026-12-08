extends Node

## Portable Phase 15 Visual QA capture runner (no hardcoded absolute paths).
## Captures all 7 Phase 15 UI & gameplay views (Business Management, Employees,
## District Expansion, Research, Competitor Overview, Objectives, Full City Gameplay).

func _ready() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(out_dir: String, fname: String) -> void:
	await _wait_frames(4)
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var path: String = out_dir.path_join(fname)
		var err: Error = img.save_png(path)
		if err == OK:
			print("[P15_CAPTURE] Saved %s (%dx%d)" % [fname, img.get_width(), img.get_height()])
		else:
			push_error("[P15_CAPTURE] Failed %s err=%d" % [path, err])


func _run() -> void:
	var out_dir: String = OS.get_environment("PHASE15_OUT_DIR")
	if out_dir.is_empty():
		out_dir = OS.get_user_data_dir().path_join("phase15_visual_qa")
	DirAccess.make_dir_recursive_absolute(out_dir)

	AssetRegistry.force_procedural_fallback = false
	AudioManager.env_density = 1
	AudioManager.day_night_enabled = true
	AudioManager.vfx_enabled = true
	AudioManager.save_settings()

	var packed := load("res://scenes/main/game_main.tscn") as PackedScene
	var gm: Node = packed.instantiate()
	get_tree().root.add_child(gm)
	await _wait_frames(6)

	# Build a realistic mid-game Stage 3 empire showcasing EVERY Phase 15 feature!
	seed(202615)
	GameState.new_game(true)
	GameState.current_stage = 3
	GameState.add_cash(550_000.0, false)
	GameState.add_research_points(120.0)
	GameState.unlock_district("harbor_industrial")
	GameState.unlock_district("midtown_commerce")

	var layout: Array[Dictionary] = [
		{"pid": "neon_quarter_0_0", "bid": "convenience_store", "lv": 3, "open": true, "price": 2},
		{"pid": "neon_quarter_1_0", "bid": "coffee_shop", "lv": 2, "open": true, "price": 1},
		{"pid": "neon_quarter_0_1", "bid": "supermarket", "lv": 2, "open": false, "price": 1},
		{"pid": "neon_quarter_1_1", "bid": "residential_tower", "lv": 3, "open": true, "price": 1},
		{"pid": "harbor_industrial_0_0", "bid": "warehouse", "lv": 2, "open": true, "price": 1},
		{"pid": "harbor_industrial_1_0", "bid": "farm", "lv": 2, "open": true, "price": 1},
		{"pid": "harbor_industrial_0_1", "bid": "manufacturing_plant", "lv": 2, "open": true, "price": 1},
		{"pid": "midtown_commerce_0_0", "bid": "arcade", "lv": 2, "open": true, "price": 0},
		{"pid": "midtown_commerce_1_0", "bid": "restaurant", "lv": 2, "open": true, "price": 2},
	]
	for item in layout:
		var pid: String = str(item["pid"])
		GameState.purchase_plot(pid)
		GameState.construct_building(pid, str(item["bid"]))
		for _l in range(1, int(item["lv"])):
			GameState.upgrade_building(pid)
		if not bool(item["open"]):
			GameState.set_building_open(pid, false)
		if int(item["price"]) != 1:
			GameState.set_building_pricing(pid, int(item["price"]))

	# Hire & assign role-matched specialists + mix of staff
	GameState.employees = [
		{"id": "emp_1", "name": "Maya Chen", "role": "Retail Associate", "skill": 3, "salary": 155.0, "productivity": 1.32, "assigned_plot_id": "neon_quarter_0_0"},
		{"id": "emp_2", "name": "Liam Vance", "role": "Shift Manager", "skill": 2, "salary": 130.0, "productivity": 1.16, "assigned_plot_id": "neon_quarter_0_0"},
		{"id": "emp_3", "name": "Sora Sato", "role": "Hospitality Lead", "skill": 2, "salary": 135.0, "productivity": 1.16, "assigned_plot_id": "neon_quarter_1_0"},
		{"id": "emp_4", "name": "Elena Reyes", "role": "Supply Analyst", "skill": 3, "salary": 160.0, "productivity": 1.32, "assigned_plot_id": "harbor_industrial_0_0"},
		{"id": "emp_5", "name": "Marcus Park", "role": "Operations Tech", "skill": 2, "salary": 130.0, "productivity": 1.16, "assigned_plot_id": "harbor_industrial_1_0"},
		{"id": "emp_6", "name": "Aria Kim", "role": "Hospitality Lead", "skill": 2, "salary": 135.0, "productivity": 1.16, "assigned_plot_id": "midtown_commerce_0_0"},
		{"id": "emp_7", "name": "Devon Cruz", "role": "Systems Engineer", "skill": 2, "salary": 145.0, "productivity": 1.16, "assigned_plot_id": ""},
	]
	GameState._next_emp_id = 8
	GameState.employees_changed.emit()

	# Complete 1 tech & start an active simulation-clock research project at ~42% progress!
	ProgressionManager.unlock_research("lean_ops")
	ProgressionManager.start_research("drone_delivery")
	EconomyManager.debug_simulate_hours(7)
	# Seed rival developments & simulate 7 days of deterministic rival progression
	for d in range(2, 9):
		ProgressionManager.on_new_day(d, {"revenue": 18000.0})
	GameState.hour = 14.0
	GameState.sim_speed = 0
	GameState.onboarding_dismissed = true
	EconomyManager.recalculate_snapshot()
	ProgressionManager.evaluate_all()

	var cw: CityWorld = gm.get_node("CityWorld") as CityWorld
	var hud: GameHUD = gm.get_node("GameHUD") as GameHUD
	var mp: ManagementPanels = hud.management_panels
	# Clear setup-burst toasts so UI screenshots are crisp and unobstructed
	if hud.toast_manager != null:
		for ch in hud.toast_manager.get_children():
			ch.queue_free()
	cw._update_day_night_lighting(14.0, true)
	cw.camera_rig.focus_on(Vector3(-4.0, 0.0, 6.0), 44.0)
	GameState.select_plot("neon_quarter_0_0")
	await _wait_frames(18)

	# 1. Business Management (Businesses Tab + Inspector side-by-side)
	hud._open_dock_tab("businesses")
	await _capture(out_dir, "p15_01_business_management.png")

	# 2. Employee Management
	hud._open_dock_tab("employees")
	await _capture(out_dir, "p15_02_employee_management.png")

	# 3. District Expansion & Stage Checklist (Overview Top)
	hud._open_dock_tab("overview")
	await _capture(out_dir, "p15_03_district_expansion.png")

	# 4. Competitor Overview (Overview scrolled cleanly to Corporate Rivals & Developments)
	await _wait_frames(3)
	mp._scroll.scroll_vertical = 1050
	await _capture(out_dir, "p15_05_competitor_overview.png")

	# 5. Research Interface (Active Simulation-Clock Project + Tree)
	hud._open_dock_tab("research")
	await _capture(out_dir, "p15_04_research_interface.png")

	# 6. Objectives & Achievements
	hud._open_dock_tab("objectives")
	await _capture(out_dir, "p15_06_objectives.png")

	# 7. Full City Gameplay (Drawer closed, Inspector open, PAUSED 3D badge visible, Research dock badge!)
	mp.close_panel()
	cw.camera_rig.focus_on(Vector3(-10.0, 0.0, 8.0), 42.0)
	await _wait_frames(18)
	await _capture(out_dir, "p15_07_full_city_gameplay.png")

	gm.queue_free()
	await _wait_frames(2)
	print("[P15_CAPTURE] DONE")
	get_tree().quit(0)
