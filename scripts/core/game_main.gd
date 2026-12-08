extends Node3D

## Root gameplay scene controller connecting the 3D CityWorld, GameHUD, and Android/Desktop lifecycle.

@onready var city_world: CityWorld = $CityWorld
@onready var game_hud: GameHUD = $GameHUD

var _paused_by_lifecycle: bool = false
var _pre_pause_sim_speed: int = 1
var lifecycle_backup_count: int = 0


func _ready() -> void:
	GameState.session_active = true
	EconomyManager.recalculate_snapshot()
	ProgressionManager.evaluate_all()

	if game_hud != null:
		game_hud.focus_world_requested.connect(_on_focus_world)
		game_hud.return_to_menu_requested.connect(_on_return_to_menu)
		game_hud.placement_confirm_requested.connect(_on_placement_confirm)
		game_hud.placement_cancel_requested.connect(_on_placement_cancel)
		game_hud.camera_rotate_requested.connect(_on_camera_rotate)
		game_hud.camera_reset_requested.connect(_on_camera_reset)

	if city_world != null and game_hud != null:
		city_world.placement_preview_changed.connect(game_hud.on_placement_preview_changed)

	if PlatformManager != null:
		PlatformManager.app_lifecycle_paused.connect(_on_app_lifecycle_paused)
		PlatformManager.app_lifecycle_resumed.connect(_on_app_lifecycle_resumed)
		PlatformManager.back_requested.connect(_on_back_requested)

	# Auto-select the starter plot on Day 1 with 0 buildings for an immediate frictionless onboarding!
	if GameState.day == 1 and GameState.buildings.is_empty():
		call_deferred("_highlight_starter_plot")


func _highlight_starter_plot() -> void:
	if GameState.plots.has("neon_quarter_0_0"):
		GameState.select_plot("neon_quarter_0_0")
		if city_world != null and city_world.camera_rig != null:
			city_world.camera_rig.focus_on(GameState.plots["neon_quarter_0_0"]["position"], 36.0)


func _on_focus_world(world_pos: Vector3) -> void:
	if city_world != null and city_world.camera_rig != null:
		city_world.camera_rig.focus_on(world_pos, 32.0)


func _on_placement_confirm() -> void:
	if city_world != null:
		city_world.confirm_pending_placement()


func _on_placement_cancel() -> void:
	if city_world != null:
		city_world.cancel_placement()


func _on_camera_rotate(delta_yaw: float) -> void:
	if city_world != null and city_world.camera_rig != null:
		city_world.camera_rig.rotate_step(delta_yaw)


func _on_camera_reset() -> void:
	if city_world != null and city_world.camera_rig != null:
		city_world.camera_rig.reset_view()


func _on_app_lifecycle_paused() -> void:
	if not GameState.session_active:
		return
	if not _paused_by_lifecycle:
		_pre_pause_sim_speed = GameState.sim_speed
		_paused_by_lifecycle = true
		if GameState.sim_speed != 0:
			GameState.set_sim_speed(0)
	if city_world != null and city_world.camera_rig != null:
		city_world.camera_rig.clear_touch_state()
	# Perform fast atomic backup on Android backgrounding/interruption
	if not GameState.buildings.is_empty() or GameState.day > 1 or GameState.total_buildings_constructed > 0:
		if SaveManager.save_lifecycle_backup():
			lifecycle_backup_count += 1


func _on_app_lifecycle_resumed() -> void:
	if not GameState.session_active:
		return
	if _paused_by_lifecycle:
		_paused_by_lifecycle = false
		GameState.set_sim_speed(_pre_pause_sim_speed)
	if PlatformManager != null:
		PlatformManager.notify_viewport_changed(true)


func _on_back_requested() -> void:
	if not GameState.session_active or game_hud == null:
		return
	game_hud.handle_back_action()


func _on_return_to_menu() -> void:
	GameState.session_active = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


func _exit_tree() -> void:
	GameState.session_active = false
	if PlatformManager != null:
		if PlatformManager.app_lifecycle_paused.is_connected(_on_app_lifecycle_paused):
			PlatformManager.app_lifecycle_paused.disconnect(_on_app_lifecycle_paused)
		if PlatformManager.app_lifecycle_resumed.is_connected(_on_app_lifecycle_resumed):
			PlatformManager.app_lifecycle_resumed.disconnect(_on_app_lifecycle_resumed)
		if PlatformManager.back_requested.is_connected(_on_back_requested):
			PlatformManager.back_requested.disconnect(_on_back_requested)


func run_qa_suite() -> Dictionary:
	return QAVerifier.run_all()
