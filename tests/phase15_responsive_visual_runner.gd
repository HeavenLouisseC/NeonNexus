extends Node

## Portable Consolidated Phase 15 Responsive UI Visual QA Runner.
## Captures live screenshots across all 4 required mobile aspect ratios
## (720x1280 [9:16], 1080x2400 [9:20], 1280x720 [16:9], 2400x1080 [20:9]) plus Desktop (1600x900),
## exercises live orientation transitions, and programmatically checks UI bounds for clipping/overlap.

var _out_dir: String = ""
var _overflow_failures: Array[String] = []


func _ready() -> void:
	_out_dir = OS.get_environment("PHASE15_VISUAL_DIR")
	if _out_dir.is_empty():
		_out_dir = ProjectSettings.globalize_path("user://phase15_responsive_captures")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run_captures")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _set_viewport_aspect(phys_w: int, phys_h: int, mobile_mode: bool) -> void:
	DisplayServer.window_set_size(Vector2i(phys_w, phys_h))
	if mobile_mode:
		PlatformManager.set_test_override(PlatformManager.PlatformOverride.MOBILE_ANDROID, 1)
	else:
		PlatformManager.set_test_override(PlatformManager.PlatformOverride.DESKTOP_WINDOWS, 0)
	await _wait_frames(6)
	PlatformManager.notify_viewport_changed(true)
	await _wait_frames(6)


func _audit_bounds(tag: String, root_ctrl: Control) -> void:
	if root_ctrl == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var check_names: Array[String] = [
		"TopBar", "BottomDock", "ManagementPanels", "InspectorPanel",
		"PlacementBanner", "OnboardingCard", "TouchCameraBar", "HeroCard"
	]
	for cname in check_names:
		var node := root_ctrl.find_child(cname, true, false) as Control
		if node != null and node.is_visible_in_tree():
			var r: Rect2 = node.get_global_rect()
			if r.position.x < -2.0 or r.end.x > vp.x + 2.0 or r.position.y < -2.0 or r.end.y > vp.y + 2.0:
				var msg: String = "%s: %s out of bounds rect=(%.0f,%.0f..%.0f,%.0f) vp=(%.0f,%.0f)" % [
					tag, cname, r.position.x, r.position.y, r.end.x, r.end.y, vp.x, vp.y
				]
				_overflow_failures.append(msg)
				print("[VIS_BOUNDS_FAIL] " + msg)


func _capture(filename: String, root_ctrl: Control) -> void:
	await _wait_frames(4)
	_audit_bounds(filename, root_ctrl)
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var path: String = _out_dir.path_join(filename)
		img.save_png(path)
		var vp: Vector2 = PlatformManager.get_viewport_size()
		print("[VIS_CAPTURE] %s (%dx%d phys, %.0fx%.0f logical)" % [filename, img.get_width(), img.get_height(), vp.x, vp.y])


func _prepare_rich_empire() -> void:
	seed(202615)
	GameState.new_game(true)
	GameState.current_stage = 3
	GameState.add_cash(165_000.0, false)
	GameState.research_points = 85.0
	GameState.unlock_district("harbor_industrial")
	GameState.purchase_plot("neon_quarter_1_0")
	GameState.purchase_plot("neon_quarter_0_1")
	GameState.purchase_plot("neon_quarter_1_1")
	GameState.purchase_plot("harbor_industrial_0_0")
	GameState.construct_building("neon_quarter_0_0", "coffee_shop")
	GameState.construct_building("neon_quarter_1_0", "convenience_store")
	GameState.construct_building("harbor_industrial_0_0", "warehouse")
	GameState.upgrade_building("neon_quarter_0_0")
	GameState.set_building_pricing("neon_quarter_0_0", 2)
	for pid in ["neon_quarter_0_0", "neon_quarter_1_0", "harbor_industrial_0_0"]:
		GameState.quick_hire_for_plot(pid)
		GameState.quick_hire_for_plot(pid)
	ProgressionManager.start_research("lean_ops")
	EconomyManager.debug_simulate_hours(18)
	ProgressionManager.evaluate_all()


func _run_captures() -> void:
	# === PART 1: MAIN MENU ACROSS PORTRAIT & LANDSCAPE ===
	var menu_scene := load("res://scenes/menus/main_menu.tscn") as PackedScene
	var menu := menu_scene.instantiate()
	add_child(menu)
	await _wait_frames(8)
	var menu_root := menu.find_child("MenuRoot", true, false) as Control

	# 720x1280 (9:16 Portrait — scaled cleanly inside 1080p monitor height at 540x960 = exact 9:16 -> 480x854 logical!)
	await _set_viewport_aspect(540, 960, true)
	await _capture("01_menu_portrait_720x1280_equiv.png", menu_root)

	# 1080x2400 (9:20 Tall Portrait — 432x960 = exact 9:20 -> 480x1067 logical!)
	await _set_viewport_aspect(432, 960, true)
	await _capture("02_menu_portrait_1080x2400_equiv.png", menu_root)

	# 1280x720 (16:9 Phone Landscape — exact 1280x720!)
	await _set_viewport_aspect(1280, 720, true)
	await _capture("03_menu_landscape_1280x720.png", menu_root)

	menu.queue_free()
	await _wait_frames(4)

	# === PART 2: LIVE CITY GAMEPLAY ACROSS ALL 4 MOBILE ASPECTS + DESKTOP ===
	_prepare_rich_empire()
	var game_scene := load("res://scenes/main/game_main.tscn") as PackedScene
	var game := game_scene.instantiate()
	add_child(game)
	await _wait_frames(10)

	var hud := game.get_node("GameHUD") as GameHUD
	var world := game.get_node("CityWorld") as CityWorld
	var hud_root := hud.find_child("HUDRoot", true, false) as Control

	# --- A. 720x1280 Portrait (9:16) ---
	await _set_viewport_aspect(540, 960, true)
	GameState.select_plot("neon_quarter_0_0")
	await _capture("04_p720_city_inspector.png", hud_root)

	# Touch Placement Preview & Confirm Banner in Portrait
	GameState.select_plot("")
	GameState.set_placement_mode("coffee_shop")
	world.preview_placement_plot("neon_quarter_0_1")
	await _capture("05_p720_touch_placement.png", hud_root)
	world.cancel_placement()

	# Management Sheets in Portrait
	hud._open_dock_tab("businesses")
	await _capture("06_p720_businesses.png", hud_root)
	hud._open_dock_tab("employees")
	await _capture("07_p720_employees.png", hud_root)
	hud._open_dock_tab("research")
	await _capture("08_p720_research.png", hud_root)
	hud._open_dock_tab("overview")
	await _capture("09_p720_overview_rivals.png", hud_root)
	hud.management_panels.close_panel()

	# --- B. 1080x2400 Tall Portrait (9:20) ---
	await _set_viewport_aspect(432, 960, true)
	GameState.select_plot("neon_quarter_0_0")
	await _capture("10_p1080_city_inspector.png", hud_root)
	hud._open_dock_tab("construction")
	await _capture("11_p1080_build_catalog.png", hud_root)
	hud._open_dock_tab("settings")
	await _capture("12_p1080_settings_touch.png", hud_root)
	hud.management_panels.close_panel()

	# --- C. 1280x720 Phone Landscape (16:9) — Live Orientation Transition! ---
	await _set_viewport_aspect(1280, 720, true)
	GameState.select_plot("neon_quarter_0_0")
	hud._open_dock_tab("businesses")
	await _capture("13_l720_side_by_side.png", hud_root)
	hud.management_panels.close_panel()

	# --- D. 2400x1080 Ultrawide Phone Landscape (20:9 -> 1600x720 exact 20:9 -> 1600x720 logical!) ---
	await _set_viewport_aspect(1600, 720, true)
	GameState.select_plot("neon_quarter_0_0")
	hud._open_dock_tab("overview")
	await _capture("14_l2400_ultrawide.png", hud_root)
	hud.management_panels.close_panel()

	# --- E. 1600x900 Desktop Windows PC Regression Check ---
	await _set_viewport_aspect(1600, 900, false)
	GameState.select_plot("neon_quarter_0_0")
	await _capture("15_desktop_1600x900.png", hud_root)

	PlatformManager.clear_test_overrides()
	print("[VIS_SUMMARY] overflow_failures=%d" % _overflow_failures.size())
	get_tree().quit(0 if _overflow_failures.is_empty() else 1)
