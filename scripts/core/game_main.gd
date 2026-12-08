extends Node3D

## Root gameplay scene controller connecting the 3D CityWorld and GameHUD.

@onready var city_world: CityWorld = $CityWorld
@onready var game_hud: GameHUD = $GameHUD


func _ready() -> void:
	GameState.session_active = true
	EconomyManager.recalculate_snapshot()
	ProgressionManager.evaluate_all()

	if game_hud != null:
		game_hud.focus_world_requested.connect(_on_focus_world)
		game_hud.return_to_menu_requested.connect(_on_return_to_menu)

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


func _on_return_to_menu() -> void:
	GameState.session_active = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


func _exit_tree() -> void:
	GameState.session_active = false


func run_qa_suite() -> Dictionary:
	return QAVerifier.run_all()
