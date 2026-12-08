extends Node

## Phase 13 Automated 19-Test QA Suite, Density Benchmark & 8-Shot Visual QA Capture Runner.
## Uses portable output paths (env PHASE13_OUT_DIR or user://screenshots/phase13) with zero hardcoded user paths.

var _out_dir: String = ""


func _ready() -> void:
	_out_dir = OS.get_environment("PHASE13_OUT_DIR")
	if _out_dir.is_empty():
		_out_dir = ProjectSettings.globalize_path("user://screenshots/phase13")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run")


func _wait_frames(n: int = 8) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var full_path: String = _out_dir.path_join(filename)
		img.save_png(full_path)
		print("[CAPTURE] Saved %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _clear_toasts(hud: GameHUD) -> void:
	if hud != null and hud.toast_manager != null:
		for ch in hud.toast_manager.get_children():
			ch.queue_free()


func _build_tier_lineup(cw: CityWorld, hud: GameHUD, bid: String, district_id: String, focus_pos: Vector3, zoom: float, filename: String) -> void:
	GameState.new_game(true)
	GameState.current_stage = 6
	GameState.add_cash(10_000_000.0, false)
	GameState.set_sim_speed(0)
	GameState.hour = 13.0
	GameState.time_updated.emit(GameState.day, GameState.hour)
	GameState.onboarding_dismissed = true
	if hud.has_node("OnboardingCard"):
		hud.get_node("OnboardingCard").visible = false
	if district_id != "neon_quarter":
		GameState.unlock_district(district_id)

	var plot_ids: Array[String] = [
		"%s_0_0" % district_id,
		"%s_1_0" % district_id,
		"%s_2_0" % district_id,
		"%s_0_1" % district_id,
		"%s_1_1" % district_id,
	]
	for i in range(plot_ids.size()):
		var pid: String = plot_ids[i]
		GameState.purchase_plot(pid)
		GameState.construct_building(pid, bid)
		for _u in range(i):
			GameState.upgrade_building(pid)

	# Show live placement ghost on adjacent owned plot
	var ghost_pid: String = "%s_2_1" % district_id
	GameState.purchase_plot(ghost_pid)
	GameState.set_placement_mode(bid)
	cw._update_ghost_on_plot(ghost_pid)
	_clear_toasts(hud)

	cw.camera_rig.focus_on(focus_pos, zoom)
	await _wait_frames(34)
	await _capture(filename)
	GameState.set_placement_mode("")


func _run() -> void:
	var game_scene: PackedScene = load("res://scenes/main/game_main.tscn")
	var game := game_scene.instantiate()
	add_child(game)
	await _wait_frames(12)

	var cw: CityWorld = game.get_node("CityWorld") as CityWorld
	var hud: GameHUD = game.get_node("GameHUD") as GameHUD

	# 1. Run full 19-test QA Suite + Economy & 24-Building Stress Audit
	var qa: Dictionary = QAVerifier.run_all()
	print("[QA_SUMMARY] passed=%d failed=%d total=%d" % [int(qa["passed"]), int(qa["failed"]), int(qa["total"])])
	var audit: Dictionary = qa.get("audit", {})
	print("[PERF_IDLE] " + JSON.stringify(audit.get("perf_idle", {})))
	print("[PERF_HEAVY_24BLD] " + JSON.stringify(audit.get("perf_heavy_24bld", {})))

	# 2. Capture Individual Upgrade Progressions (Lv1..Lv5 + Ghost) for the 3 New Buildings!
	await _build_tier_lineup(cw, hud, "warehouse", "harbor_industrial", Vector3(-16.0, 0.0, -12.5), 34.0, "phase13_1_warehouse_tiers.png")
	await _build_tier_lineup(cw, hud, "farm", "harbor_industrial", Vector3(-16.0, 0.0, -12.5), 34.0, "phase13_2_industrial_farm_tiers.png")
	await _build_tier_lineup(cw, hud, "residential_tower", "neon_quarter", Vector3(-16.0, 0.0, 12.5), 34.0, "phase13_3_residential_tiers.png")

	# 3. Build Complete 16-Building All-Blender City across All 4 Districts for Benchmarks & City Captures!
	GameState.new_game(true)
	GameState.current_stage = 6
	GameState.add_cash(80_000_000.0, false)
	GameState.onboarding_dismissed = true
	if hud.has_node("OnboardingCard"):
		hud.get_node("OnboardingCard").visible = false
	for did in ["harbor_industrial", "midtown_commerce", "apex_spire"]:
		GameState.unlock_district(did)

	var builds: Array[Dictionary] = [
		# Neon Quarter (SW): Retail Lv1/Lv3, Hospitality Lv2, Residential Lv4 (new GLB!)
		{"pid": "neon_quarter_0_0", "bid": "convenience_store", "lv": 1},
		{"pid": "neon_quarter_1_0", "bid": "coffee_shop", "lv": 2},
		{"pid": "neon_quarter_0_1", "bid": "supermarket", "lv": 3},
		{"pid": "neon_quarter_1_1", "bid": "residential_tower", "lv": 4},
		# Harbor Industrial (NW): Factory Lv4, Food Plant Lv2, Warehouse Lv4 (new GLB!), Hydro Farm Lv4 (new GLB!)
		{"pid": "harbor_industrial_0_0", "bid": "manufacturing_plant", "lv": 4},
		{"pid": "harbor_industrial_1_0", "bid": "food_factory", "lv": 2},
		{"pid": "harbor_industrial_0_1", "bid": "warehouse", "lv": 4},
		{"pid": "harbor_industrial_1_1", "bid": "farm", "lv": 4},
		# Midtown Plaza (SE): Entertainment Complex Lv5, Arcade Lv2, Hotel Lv4, Mall Lv4
		{"pid": "midtown_commerce_0_0", "bid": "entertainment_complex", "lv": 5},
		{"pid": "midtown_commerce_1_0", "bid": "arcade", "lv": 2},
		{"pid": "midtown_commerce_0_1", "bid": "hotel", "lv": 4},
		{"pid": "midtown_commerce_1_1", "bid": "shopping_mall", "lv": 4},
		# Apex Tech Spire (NE): Corporate HQ Lv5, Tech HQ Lv4, Bank Lv3, Research Lab Lv1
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

	_clear_toasts(hud)

	# 4. Steady-State Low / Medium / High Density Performance Benchmarks (at default gameplay camera zoom=42 matching Phase 12!)
	GameState.set_sim_speed(1)
	cw.camera_rig.reset_view()
	await _wait_frames(24)
	var ls: Dictionary = cw.living_sim.get_active_stats()
	print("[PHASE13_SOURCES] custom_props=%d skyline_batches=%d vehicles=%s peds=%s buildings=%d" % [
		cw.custom_props_loaded, cw.custom_skyline_batches,
		str(ls.get("vehicle_source", "")), str(ls.get("pedestrian_source", "")), cw._building_nodes.size()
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
	_clear_toasts(hud)

	# 5. Capture Remaining 5 Environmental & Full-City Visual QA Shots!
	# Shot 4: Harbor Crane & Terminal Close-up (Daytime 13:30)
	GameState.hour = 13.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(-26.0, 0.0, -39.5), 24.0)
	await _wait_frames(38)
	await _capture("phase13_4_harbor_crane_terminal.png")

	# Shot 5: Full Harbor Industrial District (Daytime 13:30)
	cw.camera_rig.focus_on(Vector3(-19.0, 0.0, -21.0), 42.0)
	await _wait_frames(38)
	await _capture("phase13_5_full_harbor_district.png")

	# Shot 6: Apex Tech Spire & Towering Batched Distant Apex Skyline across Neon Bay (Dusk 19:15)
	GameState.hour = 19.25
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(24.0, 0.0, -24.0), 72.0)
	await _wait_frames(38)
	await _capture("phase13_6_apex_skyline.png")

	# Shot 7: Complete City Panoramic Daytime (12:30)
	GameState.hour = 12.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(0.0, 0.0, 0.0), 58.0)
	await _wait_frames(38)
	await _capture("phase13_7_full_city_day.png")

	# Shot 8: Complete City Panoramic Nighttime (22:30)
	GameState.hour = 22.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	cw.camera_rig.focus_on(Vector3(0.0, 0.0, 0.0), 58.0)
	await _wait_frames(38)
	await _capture("phase13_8_full_city_night.png")

	print("[PHASE13_RUNNER] ALL CHECKS COMPLETE!")
	get_tree().quit(0 if int(qa["failed"]) == 0 else 1)
