extends Node

## Phase 14 Repeatable Performance Benchmark & Visual QA Suite.
## Modes via PHASE14_MODE env var:
##   "benchmark" -> 3 cameras x 3 densities (90-frame per-frame stats) + 24-bld stress + 3x scene reload leak test
##   "visual"    -> 12 Stage 9 Visual QA 1600x900 captures (zero hardcoded absolute paths)

var _out_dir: String = ""


func _ready() -> void:
	_out_dir = OS.get_environment("PHASE14_OUT_DIR")
	if _out_dir.is_empty():
		_out_dir = ProjectSettings.globalize_path("user://screenshots/phase14")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	if OS.get_environment("PHASE14_MOBILE") == "1" and PlatformManager != null:
		PlatformManager.set_test_override(PlatformManager.PlatformOverride.MOBILE_ANDROID, 1)
	call_deferred("_run")


func _wait_frames(n: int = 10) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_out_dir.path_join(filename))
		print("[CAPTURE] Saved %s (%dx%d)" % [filename, img.get_width(), img.get_height()])


func _clear_toasts(hud: GameHUD) -> void:
	if hud != null and hud.toast_manager != null:
		for ch in hud.toast_manager.get_children():
			ch.queue_free()


func _setup_standard_16_city(hud: GameHUD) -> void:
	GameState.new_game(true)
	GameState.current_stage = 6
	GameState.add_cash(80_000_000.0, false)
	GameState.hour = 13.0
	GameState.time_updated.emit(GameState.day, GameState.hour)
	GameState.onboarding_dismissed = true
	if hud != null and hud.has_node("OnboardingCard"):
		hud.get_node("OnboardingCard").visible = false
	for did in ["harbor_industrial", "midtown_commerce", "apex_spire"]:
		GameState.unlock_district(did)

	var builds: Array[Dictionary] = [
		{"pid": "neon_quarter_0_0", "bid": "convenience_store", "lv": 1},
		{"pid": "neon_quarter_1_0", "bid": "coffee_shop", "lv": 2},
		{"pid": "neon_quarter_0_1", "bid": "supermarket", "lv": 3},
		{"pid": "neon_quarter_1_1", "bid": "residential_tower", "lv": 4},
		{"pid": "harbor_industrial_0_0", "bid": "manufacturing_plant", "lv": 4},
		{"pid": "harbor_industrial_1_0", "bid": "food_factory", "lv": 2},
		{"pid": "harbor_industrial_0_1", "bid": "warehouse", "lv": 4},
		{"pid": "harbor_industrial_1_1", "bid": "farm", "lv": 4},
		{"pid": "midtown_commerce_0_0", "bid": "entertainment_complex", "lv": 5},
		{"pid": "midtown_commerce_1_0", "bid": "arcade", "lv": 2},
		{"pid": "midtown_commerce_0_1", "bid": "hotel", "lv": 4},
		{"pid": "midtown_commerce_1_1", "bid": "shopping_mall", "lv": 4},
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


func _sample_window(frame_count: int = 75) -> Dictionary:
	var dts: Array[float] = []
	var total_t: float = 0.0
	var max_dt: float = 0.0001
	var t_prev: int = Time.get_ticks_usec()
	for _i in range(frame_count):
		await get_tree().process_frame
		var t_now: int = Time.get_ticks_usec()
		var dt: float = maxf(0.0001, float(t_now - t_prev) / 1_000_000.0)
		t_prev = t_now
		dts.append(dt)
		total_t += dt
		if dt > max_dt:
			max_dt = dt
	dts.sort()
	var p99_idx: int = clampi(int(floor(float(dts.size() - 1) * 0.99)), 0, dts.size() - 1)
	var p99_dt: float = dts[p99_idx]
	var avg_fps: float = float(dts.size()) / maxf(0.001, total_t)
	var avg_ms: float = (total_t / float(dts.size())) * 1000.0
	return {
		"avg_fps": snappedf(avg_fps, 0.1),
		"min_fps": snappedf(1.0 / max_dt, 0.1),
		"p99_low_fps": snappedf(1.0 / p99_dt, 0.1),
		"avg_ms": snappedf(avg_ms, 0.2),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"render_objs": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"tris": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"peak_mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0, 0.1),
	}


func _run() -> void:
	var mode: String = OS.get_environment("PHASE14_MODE")
	if mode.is_empty():
		mode = "benchmark"

	var game_scene: PackedScene = load("res://scenes/main/game_main.tscn")
	var game := game_scene.instantiate()
	add_child(game)
	await _wait_frames(15)

	var cw: CityWorld = game.get_node("CityWorld") as CityWorld
	var hud: GameHUD = game.get_node("GameHUD") as GameHUD

	if mode == "benchmark":
		await _run_benchmarks(cw, hud, game, game_scene)
	elif mode == "visual":
		await _run_visual_qa(cw, hud)
	elif mode == "qa":
		var qa: Dictionary = QAVerifier.run_all()
		print("[QA_SUMMARY] passed=%d failed=%d total=%d" % [int(qa["passed"]), int(qa["failed"]), int(qa["total"])])
		get_tree().quit(0 if int(qa["failed"]) == 0 else 1)
		return

	print("[PHASE14_RUNNER] DONE mode=%s" % mode)
	get_tree().quit(0)


func _run_benchmarks(cw: CityWorld, hud: GameHUD, game: Node, game_scene: PackedScene) -> void:
	_setup_standard_16_city(hud)
	GameState.set_sim_speed(1)
	await _wait_frames(20)

	var cameras: Array[Dictionary] = [
		{"name": "DISTRICT_34M", "pos": Vector3(-16.0, 0.0, 12.5), "zoom": 34.0},
		{"name": "DEFAULT_42M",  "pos": Vector3(-16.0, 0.0, 14.0), "zoom": 42.0},
		{"name": "WIDE_58M",     "pos": Vector3(0.0, 0.0, 0.0),    "zoom": 58.0},
	]
	var densities: Array[Dictionary] = [
		{"idx": 0, "name": "LOW"},
		{"idx": 1, "name": "MEDIUM"},
		{"idx": 2, "name": "HIGH"},
	]

	for cam in cameras:
		cw.camera_rig.focus_on(cam["pos"], float(cam["zoom"]))
		# Force instant camera settle so every run measures exact identical framing
		cw.camera_rig.position = cam["pos"]
		cw.camera_rig._camera.position.z = float(cam["zoom"])
		await _wait_frames(20)
		for dens in densities:
			AudioManager.env_density = int(dens["idx"])
			AudioManager.settings_changed.emit()
			await _wait_frames(15)
			var m: Dictionary = await _sample_window(75)
			var st: Dictionary = cw.living_sim.get_active_stats()
			print("[BENCH] %s | %s | avg_fps=%.1f min_fps=%.1f p99_fps=%.1f avg_ms=%.2f | dc=%d robj=%d tris=%d | nodes=%d mem=%.1fMB peak=%.1fMB | peds=%d vehs=%d" % [
				str(cam["name"]), str(dens["name"]),
				float(m["avg_fps"]), float(m["min_fps"]), float(m["p99_low_fps"]), float(m["avg_ms"]),
				int(m["draw_calls"]), int(m["render_objs"]), int(m["tris"]),
				int(m["nodes"]), float(m["mem_mb"]), float(m["peak_mem_mb"]),
				int(st["pedestrians"]), int(st["vehicles"]),
			])

	# 24-Building Stress Scenario at Default & Wide camera (Medium density)
	AudioManager.env_density = 1
	AudioManager.settings_changed.emit()
	var defs: Array[BusinessDefinition] = BusinessCatalog.get_all_definitions()
	var plot_keys: Array = GameState.plots.keys()
	var added: int = 0
	for i in range(plot_keys.size()):
		if GameState.buildings.size() >= 24:
			break
		var pid: String = str(plot_keys[i])
		if GameState.buildings.has(pid):
			continue
		GameState.purchase_plot(pid)
		var def: BusinessDefinition = defs[(i + 7) % defs.size()]
		if GameState.construct_building(pid, def.id):
			var tgt_lv: int = 1 + (i % 5)
			for _u in range(1, tgt_lv):
				GameState.upgrade_building(pid)
			added += 1
	_clear_toasts(hud)
	for cam in [cameras[1], cameras[2]]:
		cw.camera_rig.focus_on(cam["pos"], float(cam["zoom"]))
		cw.camera_rig.position = cam["pos"]
		cw.camera_rig._camera.position.z = float(cam["zoom"])
		await _wait_frames(20)
		var sm: Dictionary = await _sample_window(75)
		print("[STRESS_24BLD] %s | blds=%d | avg_fps=%.1f min_fps=%.1f p99_fps=%.1f avg_ms=%.2f | dc=%d robj=%d tris=%d | nodes=%d mem=%.1fMB peak=%.1fMB" % [
			str(cam["name"]), GameState.buildings.size(),
			float(sm["avg_fps"]), float(sm["min_fps"]), float(sm["p99_low_fps"]), float(sm["avg_ms"]),
			int(sm["draw_calls"]), int(sm["render_objs"]), int(sm["tris"]),
			int(sm["nodes"]), float(sm["mem_mb"]), float(sm["peak_mem_mb"]),
		])

	# Repeated Scene Reload Memory Leak Audit (3 reload cycles)
	game.queue_free()
	await _wait_frames(10)
	for cycle in range(1, 4):
		var g2 := game_scene.instantiate()
		add_child(g2)
		await _wait_frames(15)
		var mem_on: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		var objs_on: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var orph_on: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		g2.queue_free()
		await _wait_frames(12)
		var mem_off: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		var objs_off: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var orph_off: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		print("[RELOAD_CYCLE_%d] loaded_mem=%.1fMB objs=%d orph=%d | freed_mem=%.1fMB objs=%d orph=%d" % [
			cycle, mem_on, objs_on, orph_on, mem_off, objs_off, orph_off
		])


func _run_visual_qa(cw: CityWorld, hud: GameHUD) -> void:
	_setup_standard_16_city(hud)
	GameState.set_sim_speed(1)
	AudioManager.env_density = 1
	AudioManager.settings_changed.emit()

	var shots: Array[Dictionary] = [
		{"file": "p14_01_district_day.png",  "pos": Vector3(-16.0, 0.0, 12.5), "zoom": 34.0, "hour": 13.0, "dens": 1},
		{"file": "p14_02_district_night.png","pos": Vector3(-16.0, 0.0, 12.5), "zoom": 34.0, "hour": 22.5, "dens": 1},
		{"file": "p14_03_default_day.png",   "pos": Vector3(-16.0, 0.0, 14.0), "zoom": 42.0, "hour": 13.0, "dens": 1},
		{"file": "p14_04_default_night.png", "pos": Vector3(-16.0, 0.0, 14.0), "zoom": 42.0, "hour": 22.5, "dens": 1},
		{"file": "p14_05_wide_day.png",      "pos": Vector3(0.0, 0.0, 0.0),    "zoom": 58.0, "hour": 13.0, "dens": 1},
		{"file": "p14_06_wide_night.png",    "pos": Vector3(0.0, 0.0, 0.0),    "zoom": 58.0, "hour": 22.5, "dens": 1},
		{"file": "p14_07_harbor.png",        "pos": Vector3(-24.0, 0.0, -34.0),"zoom": 32.0, "hour": 13.5, "dens": 1},
		{"file": "p14_08_skyline.png",       "pos": Vector3(24.0, 0.0, -24.0), "zoom": 72.0, "hour": 19.25,"dens": 1},
		{"file": "p14_09_density_low.png",   "pos": Vector3(-4.0, 0.0, 2.0),   "zoom": 28.0, "hour": 14.0, "dens": 0},
		{"file": "p14_10_density_med.png",   "pos": Vector3(-4.0, 0.0, 2.0),   "zoom": 28.0, "hour": 14.0, "dens": 1},
		{"file": "p14_11_density_high.png",  "pos": Vector3(-4.0, 0.0, 2.0),   "zoom": 28.0, "hour": 14.0, "dens": 2},
	]
	for sh in shots:
		AudioManager.env_density = int(sh["dens"])
		AudioManager.settings_changed.emit()
		GameState.hour = float(sh["hour"])
		GameState.time_updated.emit(GameState.day, GameState.hour)
		cw.camera_rig.focus_on(sh["pos"], float(sh["zoom"]))
		cw.camera_rig.position = sh["pos"]
		cw.camera_rig._camera.position.z = float(sh["zoom"])
		_clear_toasts(hud)
		await _wait_frames(22)
		await _capture(str(sh["file"]))

	# Shot 12: Building Upgrade Tiers (Lv1..Lv5 Warehouse + Retail + Residential)
	GameState.new_game(true)
	GameState.current_stage = 6
	GameState.add_cash(15_000_000.0, false)
	GameState.set_sim_speed(0)
	GameState.hour = 13.0
	GameState.time_updated.emit(GameState.day, GameState.hour)
	var pids: Array[String] = ["neon_quarter_0_0", "neon_quarter_1_0", "neon_quarter_2_0", "neon_quarter_0_1", "neon_quarter_1_1"]
	for i in range(pids.size()):
		GameState.purchase_plot(pids[i])
		GameState.construct_building(pids[i], "residential_tower" if i % 2 == 0 else "convenience_store")
		for _u in range(i):
			GameState.upgrade_building(pids[i])
	_clear_toasts(hud)
	cw.camera_rig.focus_on(Vector3(-16.0, 0.0, 12.5), 36.0)
	cw.camera_rig.position = Vector3(-16.0, 0.0, 12.5)
	cw.camera_rig._camera.position.z = 36.0
	await _wait_frames(20)
	await _capture("p14_12_upgrade_tiers.png")
