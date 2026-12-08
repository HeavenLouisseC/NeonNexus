extends Node

## Automated Phase 11 GUI Visual Capture, 12-Test QA Suite & Density Performance Benchmark Runner.
## Run via: godot --path . res://tests/phase11_visual_runner.tscn

const OUT_DIR: String = "C:/Users/ASUS/.gemini/antigravity/brain/bb196685-1358-4427-981a-dbf50f5f5e5c/scratch"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run_sequence")


func _wait_frames(n: int = 8) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(OUT_DIR + "/" + filename)
		print("[CAPTURE] Saved " + filename + " (%dx%d)" % [img.get_width(), img.get_height()])


func _run_sequence() -> void:
	# 1. Mount Main Menu and capture screenshot
	var menu_scene: PackedScene = load("res://scenes/menus/main_menu.tscn")
	var menu := menu_scene.instantiate()
	add_child(menu)
	await _wait_frames(18)
	await _capture("phase11_1_main_menu.png")
	menu.queue_free()
	await _wait_frames(4)

	# 2. Mount GameMain and run full 12-test QA Suite + Audit
	var game_scene: PackedScene = load("res://scenes/main/game_main.tscn")
	var game := game_scene.instantiate()
	add_child(game)
	await _wait_frames(12)

	var qa: Dictionary = QAVerifier.run_all()
	print("[QA_SUMMARY] passed=%d failed=%d total=%d" % [int(qa["passed"]), int(qa["failed"]), int(qa["total"])])
	var audit: Dictionary = qa.get("audit", {})
	print("[PERF_IDLE] " + JSON.stringify(audit.get("perf_idle", {})))
	print("[PERF_HEAVY_24BLD] " + JSON.stringify(audit.get("perf_heavy_24bld", {})))

	# 3. Verify Inspector Out-of-Bounds Fix on the exact $2,900 Available Plot (neon_quarter_0_1)
	GameState.new_game(true)
	GameState.set_sim_speed(0)
	GameState.hour = 13.0
	GameState.time_updated.emit(GameState.day, GameState.hour)
	GameState.construct_building("neon_quarter_0_0", "convenience_store")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.quick_hire_for_plot("neon_quarter_0_0")
	GameState.select_plot("neon_quarter_0_1")
	await _wait_frames(12)

	var hud: GameHUD = game.get_node("GameHUD") as GameHUD
	var insp: InspectorPanel = hud.inspector_panel
	var vp_w: float = get_viewport().get_visible_rect().size.x
	var insp_right: float = insp.position.x + insp.size.x
	print("[INSPECTOR_BOUNDS] pos_x=%.1f width=%.1f right=%.1f vp_w=%.1f within_bounds=%s" % [
		insp.position.x, insp.size.x, insp_right, vp_w, str(insp_right <= vp_w + 0.5)
	])
	await _capture("phase11_2_inspector_fix.png")

	# 4. Build a rich Living City across districts & measure Low/Medium/High density performance
	GameState.current_stage = 5
	GameState.add_cash(8_000_000.0, false)
	for did in ["harbor_industrial", "midtown_commerce", "apex_spire"]:
		GameState.unlock_district(did)
	var builds: Array[Dictionary] = [
		{"pid": "neon_quarter_1_0", "bid": "coffee_shop", "lv": 1},
		{"pid": "neon_quarter_0_1", "bid": "residential_tower", "lv": 3},
		{"pid": "neon_quarter_1_1", "bid": "supermarket", "lv": 2},
		{"pid": "harbor_industrial_0_0", "bid": "warehouse", "lv": 3},
		{"pid": "harbor_industrial_1_0", "bid": "manufacturing_plant", "lv": 3},
		{"pid": "harbor_industrial_0_1", "bid": "farm", "lv": 3},
		{"pid": "midtown_commerce_0_0", "bid": "hotel", "lv": 4},
		{"pid": "midtown_commerce_1_0", "bid": "arcade", "lv": 2},
		{"pid": "apex_spire_0_0", "bid": "corporate_hq", "lv": 5},
		{"pid": "apex_spire_1_0", "bid": "tech_hq", "lv": 4},
		{"pid": "apex_spire_0_1", "bid": "research_lab", "lv": 1},
	]
	for item in builds:
		GameState.purchase_plot(str(item["pid"]))
		GameState.construct_building(str(item["pid"]), str(item["bid"]))
		for _l in range(1, int(item["lv"])):
			GameState.upgrade_building(str(item["pid"]))

	var cw: CityWorld = game.get_node("CityWorld") as CityWorld
	GameState.set_sim_speed(1)
	for d_idx in [0, 1, 2]:
		AudioManager.env_density = d_idx
		AudioManager.settings_changed.emit()
		await get_tree().create_timer(1.25).timeout
		var stats: Dictionary = cw.living_sim.get_active_stats()
		print("[DENSITY_%s] peds=%d vehs=%d steam=%d drones=%d fps=%.1f draw_calls=%d primitives=%d mem_mb=%.1f" % [
			AudioManager.get_density_label().to_upper(),
			int(stats["pedestrians"]), int(stats["vehicles"]), int(stats["steam_puffs"]), int(stats["drones"]),
			Performance.get_monitor(Performance.TIME_FPS),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		])
	AudioManager.env_density = 1
	AudioManager.settings_changed.emit()

	# 5. Daytime Living City Screenshot (zoomed nicely over Neon Quarter & Central Plaza)
	GameState.hour = 12.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	GameState.select_plot("neon_quarter_1_0")
	cw.camera_rig.focus_on(Vector3(-8.5, 0.0, 8.5), 30.0)
	await _wait_frames(35)
	await _capture("phase11_3_day_living_city.png")

	# 6. Nighttime Living City Screenshot (22:30 over Central Plaza, Harbor & Apex Spire!)
	GameState.hour = 22.5
	GameState.time_updated.emit(GameState.day, GameState.hour)
	GameState.select_plot("")
	cw.camera_rig.focus_on(Vector3(-2.0, 0.0, -4.0), 46.0)
	await _wait_frames(35)
	await _capture("phase11_4_night_living_city.png")

	# 7. Settings Mixer & Living City Density Screenshot
	hud._open_dock_tab("settings")
	await _wait_frames(10)
	await _capture("phase11_5_settings_mixer.png")

	print("[PHASE11_RUNNER] ALL CHECKS COMPLETE!")
	get_tree().quit(0 if int(qa["failed"]) == 0 else 1)
