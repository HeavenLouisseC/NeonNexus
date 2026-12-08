class_name BuildingInstance
extends Node3D

## Runtime 3D representation of a constructed player business.
## Handles visual level evolution, pop-up animations, rotating landmark crowns,
## status alerts, and floating 3D cash popups.

var plot_id: String = ""
var business_id: String = ""
var current_level: int = 1
var roof_height: float = 4.0

var _visual_root: Node3D
var _holo_rotor: Node3D
var _status_label: Label3D
var _popups_root: Node3D
var _level_label: Label3D


func setup(p_plot_id: String, p_business_id: String, p_level: int, animate_spawn: bool = true) -> void:
	plot_id = p_plot_id
	business_id = p_business_id
	current_level = p_level
	name = "Building_" + p_plot_id

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_popups_root = Node3D.new()
	_popups_root.name = "Popups"
	add_child(_popups_root)

	_status_label = Label3D.new()
	_status_label.name = "StatusBadge"
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.no_depth_test = true
	_status_label.font_size = 32
	_status_label.pixel_size = 0.013
	_status_label.outline_size = 10
	_status_label.outline_modulate = Color(0.03, 0.05, 0.1, 0.95)
	_status_label.visible = false
	add_child(_status_label)

	_level_label = Label3D.new()
	_level_label.name = "LevelBadge"
	_level_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_level_label.font_size = 28
	_level_label.pixel_size = 0.011
	_level_label.outline_size = 8
	_level_label.outline_modulate = Color(0.03, 0.05, 0.1, 0.9)
	_level_label.modulate = Color(0.88, 0.96, 1.0, 0.92)
	add_child(_level_label)

	rebuild_visuals(p_level, animate_spawn)


func rebuild_visuals(new_level: int, animate: bool = true) -> void:
	current_level = new_level
	for child in _visual_root.get_children():
		_visual_root.remove_child(child)
		child.queue_free()
	_holo_rotor = null

	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		return

	roof_height = BuildingMeshBuilder.build_building(_visual_root, def, current_level)
	_holo_rotor = _visual_root.get_node_or_null("HoloRotor")

	_level_label.text = "%s  Lv.%d" % [def.display_name, current_level]
	_level_label.position = Vector3(0.0, roof_height + 1.15, 0.0)
	_status_label.position = Vector3(0.0, roof_height + 2.05, 0.0)

	if animate:
		_visual_root.scale = Vector3(1.0, 0.08, 1.0)
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", Vector3.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func update_status_indicator(status_text: String) -> void:
	if _status_label == null:
		return
	if status_text.begins_with("Operating at Loss"):
		_status_label.text = "! LOSING MONEY"
		_status_label.modulate = Color(1.0, 0.32, 0.42)
		_status_label.visible = true
	elif status_text.begins_with("Understaffed"):
		_status_label.text = "! NEEDS STAFF"
		_status_label.modulate = Color(1.0, 0.78, 0.22)
		_status_label.visible = true
	elif status_text == "Supply Bottleneck":
		_status_label.text = "! LOW SUPPLY"
		_status_label.modulate = Color(1.0, 0.58, 0.24)
		_status_label.visible = true
	else:
		_status_label.visible = false


func show_cash_popup(amount: float) -> void:
	if _popups_root == null or not is_inside_tree():
		return
	var lbl := Label3D.new()
	lbl.text = FormatUtils.money_signed(amount)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 40
	lbl.pixel_size = 0.014
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.02, 0.04, 0.09, 0.95)
	lbl.modulate = Color(0.18, 0.98, 0.62, 1.0) if amount >= 0.0 else Color(1.0, 0.32, 0.42, 1.0)
	var start_pos := Vector3(randf_range(-0.6, 0.6), roof_height + 1.8, randf_range(-0.6, 0.6))
	lbl.position = start_pos
	_popups_root.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position", start_pos + Vector3(0.0, 3.2, 0.0), 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.45).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)


func _process(delta: float) -> void:
	if _holo_rotor != null:
		_holo_rotor.rotation.y += delta * 0.95
