extends Node

## Phase 12 Visual Capture, Fallback Verification & Performance Benchmark Runner.
## Run via: godot --path . res://tests/phase12_visual_runner.tscn (PHASE12_MODE=full)

const OUT_DIR: String = "C:/Users/ASUS/.gemini/antigravity/brain/bb196685-1358-4427-981a-dbf50f5f5e5c/scratch"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run")


func _wait_frames(n: int = 8) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(OUT_DIR + "/" + filename)
		print("[CAPTURE] Saved %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _run() -> void:
	var mode: String = OS.get_environment("PHASE12_MODE")
	if mode.is_empty():
		mode = "full"

	# 1. Capture Main Menu with upgraded Blender 3D demo skyline!
	if mode == "full":
		var menu_scene: PackedScene = load("res://scenes/menus/main_menu.tscn")
		var menu := menu_scene.instantiate()
		add_child(menu)
		await _wait_frames(20)
		await _capture("phase12_1_main_menu.png")
		menu.queue_free()
		await _wait_frames(4)

	# 2. Mount GameMain & run full 15-test QA suite + economy/stress audit
	var game_scene: PackedScene = load("res://scenes/main/game_main.tscn")
	var game := game_scene.instantiate()
	add_child(game)
	await _wait_frames(12)

	var cw: CityWorld = game.get_node("CityWorld") as CityWorld
	var hud: GameHUD = game.get_node("GameHUD") as GameHUD
	var qa: Dictionary = QAVerifier.run_all()
	print("[QA_SUMMARY] passed=%d failed=%d total=%d" % [int(qa["passed"]), int(qa["failed"]), int(qa["total"])])
	var audit: Dictionary = qa.get("audit", {})
	print("[PERF_IDLE] " + JSON.stringify(audit.get("perf_idle", {})))
	print("[PERF_HEAVY_24BLD] " + JSON.stringify(audit.get("perf_heavy_24bld", {})))

	if mode == "full":
		await _run_full_showcase(cw, hud)

	print("[PHASE12_RUNNER] DONE mode=%s" % mode)
	get_tree().quit(0 if int(qa["failed"]) == 0 else 1)


func _run_full_showcase(cw: CityWorld, hud: GameHUD) -> void:
	# Verify Inspector Bounds remain clean after Phase 12
	GameState.new_game(true)
	GameState.select_plot("neon_quarter_0_1")
	await _wait_frames(6)
	var insp: InspectorPanel = hud.inspector_panel
	var vp_w: float = get_viewport().get_visible_rect().size.x
	var insp_right: float = insp.position.x + insp.size.x
	print("[INSPECTOR_BOUNDS] pos_x=%.1f width=%.1f right=%.1f vp_w=%.1f within_bounds=%s" % [
		insp.position.x, insp.size.x, insp_right, vp_w, str(insp_right <= vp_w + 0.5)
	])
	GameState.select_plot("")
	GameState.onboarding_dismissed = true
	if hud.has_node("OnboardingCard"):
		hud.get_node("OnboardingCard").visible = false

	# Construct a complete, cohesive 14-building Neon Nexus city showcasing ALL 7 Blender signature buildings + procedural siblings across ALL 4 districts!
	GameState.current_stage = 6
	GameState.add_cash(80_000_000.0, false)
	for did in ["harbor_industrial", "midtown_commerce", "apex_spire"]:
		GameState.unlock_district(did)

	var builds: Array[Dictionary] = [
		# Neon Quarter (SW): Retail (Lv1, Lv3), Hospitality Bistro (Lv2), Residential (procedural Lv3)
		{"pid": "neon_quarter_0_0", "bid": "convenience_store", "lv": 1},
		{"pid": "neon_quarter_1_0", "bid": "coffee_shop", "lv": 2},
		{"pid": "neon_quarter_0_1", "bid": "supermarket", "lv": 3},
		{"pid": "neon_quarter_1_1", "bid": "residential_tower", "lv": 3},
		# Harbor Industrial (NW): Industrial Factory (Lv2, Lv4), Logistics Warehouse (procedural Lv3), Hydro Farm (procedural Lv3)
		{"pid": "harbor_industrial_0_0", "bid": "manufacturing_plant", "lv": 4},
		{"pid": "harbor_industrial_1_0", "bid": "food_factory", "lv": 2},
		{"pid": "harbor_industrial_0_1", "bid": "warehouse", "lv": 3},
		{"pid": "harbor_industrial_1_1", "bid": "farm", "lv": 3},
		# Midtown Plaza (SE): Entertainment Venue (Lv2, Lv5 Dome), Hotel (Hospitality Lv4), Shopping Mall (Retail Lv4)
		{"pid": "midtown_commerce_0_0", "bid": "entertainment_complex", "lv": 5},
		{"pid": "midtown_commerce_1_0", "bid": "arcade", "lv": 2},
		{"pid": "midtown_commerce_0_1", "bid": "hotel", "lv": 4},
		{"pid": "midtown_commerce_1_1", "bid": "shopping_mall", "lv": 4},
		# Apex Tech Spire (NE): Corporate HQ (Lv5), Technology HQ (Lv4), Financial Bank (Lv3), Research Lab (Lv1 with rotor!)
		{"pid": "apex_spire_0_0", "bid": "corporate_hq", "lv": 5},
		{"pid": "apex_spire_1_0", "bid": "tech_hq", "lv": 4},
		{"pid": "apex_spire_0_1", "bid": "bank", "lv": 3},
		{"pid": "apex_spire_1_1", "bid": "research_lab", "lv": 1},
	]
	for item in builds:
		var pid: String = str(item["pid"])
		GameState.purchase_plot(pid)
		GameState.construct_building(pid, str(item["bid"]))
		for _u in range(1, int(item["lv"])):
			GameState.upgrade_building(pid)

	# Clear toast stack visually before capturing clean skyline shots
	if hud.toast_manager != null:
		for ch in hud.toast_manager.get_children():
			ch.queue_free()

	# Steady-state Low / Medium / High density benchmarks (matching Phase 11 methodology!)
	GameState.set_sim_speed(1)
	var ls_init: Dictionary = cw.living_sim.get_active_stats()
	print("[PHASE12_SOURCES] custom_props=%d vehicles=%s peds=%s buildings=%d" % [
		cw.custom_props_loaded, str(ls_init.get("vehicle_source", "")), str(ls_init.get("pedestrian_source", "")), cw._building_nodes.size()
	])
	for d_idx in [0, 1, 2]:
		AudioManager.env_density = d_idx
		AudioManager.settings_changed.emit()
		await get_tree().create_timer(1.25).timeout
		var st: Dictionary = cw.living_sim.get_active_stats()
		print("[DENSITY_%s] peds=%d vehs=%d steam=%d drones=%d fps=%.1f draw_calls=%d primitives=%d mem_mb=%.1f" % [
			AudioManager.get_density_label().to_upper(),
			int(st["pedestrians"]), int(st["vehicles"]), int(st["steam_puffs"]), int(st["drones"]),
			Performance.get_monitor(Performance.TIME_FPS),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		])
	AudioManager.env_density = 1
	AudioManager.settings_changed.emit()

	# Clear any toasts triggered during sim ticks
	if hud.toast_manager != null:
		for ch in hud.toast_manager.get_children():
			ch.queue_free()

	# --- VISUAL QA CAPTURES ---
	# 2. Neon Quarter (Daytime): Retail Lv1/3 + Hospitality Bistro Lv2 + Benches + Trees + Lamps
	GameState.hour = 12.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(-12.5, 0.0, 13.0), 28.0)
	await _wait_frames(38)
	await _capture("phase12_2_neon_quarter_retail_food.png")

	# 3. Harbor Industrial (Daytime): Factories Lv2/4 + Steam + Warehouse Drones + Shipping Containers
	cw.camera_rig.focus_on(Vector3(-14.5, 0.0, -15.5), 32.0)
	await _wait_frames(38)
	await _capture("phase12_3_harbor_industrial.png")

	# 4. Midtown Plaza (Synthwave Dusk 19:00): Entertainment Dome Lv5 + Arcade Lv2 + Hotel Lv4 + Mall Lv4 + Holo-Kiosks
	GameState.hour = 19.0
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(13.0, 0.0, 12.5), 32.0)
	await _wait_frames(38)
	await _capture("phase12_4_midtown_entertainment.png")

	# 5. Apex Tech Spire (Daytime 13:30): Corporate HQ Lv5 + Tech HQ Lv4 + Bank Lv3 + Research Lab Lv1 + Transit Shelters
	GameState.hour = 13.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(12.5, 0.0, -12.0), 34.0)
	await _wait_frames(38)
	await _capture("phase12_5_apex_tech_financial.png")

	# 6. Central Plaza Roundabout Close-up (Daytime 14:00): Vehicles + Pedestrians + Nexus Monument + Streetlamps
	GameState.hour = 14.0
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(0.0, 0.0, 1.0), 20.0)
	await _wait_frames(38)
	await _capture("phase12_6_traffic_pedestrians_closeup.png")

	# 7. Complete City Panoramic Daytime (12:30)
	GameState.hour = 12.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(0.0, 0.0, 2.0), 56.0)
	await _wait_frames(38)
	await _capture("phase12_7_full_city_day.png")

	# 8. Complete City Panoramic Nighttime (22:30)
	GameState.hour = 22.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(0.0, 0.0, 2.0), 56.0)
	await _wait_frames(38)
	await _capture("phase12_8_full_city_night.png")
