class_name BuildingInstance
extends Node3D

## Runtime 3D representation of a constructed player business.
## Handles 5-tier visual evolution, construction/upgrade VFX bursts, operational rotors,
## landmark crowns, status alerts, and floating 3D cash popups.

var plot_id: String = ""
var business_id: String = ""
var current_level: int = 1
var roof_height: float = 4.0

var _visual_root: Node3D
var _holo_rotor: Node3D
var _activity_rotor: Node3D
var _status_label: Label3D
var _popups_root: Node3D
var _fx_root: Node3D
var _level_label: Label3D


func setup(p_plot_id: String, p_business_id: String, p_level: int, animate_spawn: bool = true) -> void:
	plot_id = p_plot_id
	business_id = p_business_id
	current_level = p_level
	name = "Building_" + p_plot_id

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_fx_root = Node3D.new()
	_fx_root.name = "FxRoot"
	add_child(_fx_root)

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
	_status_label.visibility_range_end = 96.0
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
	_level_label.visibility_range_end = 74.0
	add_child(_level_label)

	rebuild_visuals(p_level, animate_spawn, false)


func rebuild_visuals(new_level: int, animate: bool = true, is_upgrade: bool = false) -> void:
	current_level = new_level
	for child in _visual_root.get_children():
		_visual_root.remove_child(child)
		child.queue_free()
	_holo_rotor = null
	_activity_rotor = null

	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		return

	roof_height = BuildingMeshBuilder.build_building(_visual_root, def, current_level)
	_holo_rotor = _visual_root.find_child("*HoloRotor*", true, false) as Node3D
	_activity_rotor = _visual_root.find_child("*ActivityRotor*", true, false) as Node3D
	# Disable idle per-frame _process() on buildings without animated rotors!
	set_process(_holo_rotor != null or _activity_rotor != null)

	_level_label.text = "%s  Lv.%d" % [def.display_name, current_level]
	_level_label.position = Vector3(0.0, roof_height + 1.15, 0.0)
	_status_label.position = Vector3(0.0, roof_height + 2.05, 0.0)

	if animate:
		_visual_root.scale = Vector3(1.0, 0.08, 1.0)
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if AudioManager == null or AudioManager.vfx_enabled:
			_spawn_ring_burst(Color(1.0, 0.84, 0.22) if is_upgrade else def.neon_color, is_upgrade)


func _spawn_ring_burst(col: Color, celebrate_sparkles: bool) -> void:
	if _fx_root == null or not is_inside_tree():
		return
	var ring := MeshInstance3D.new()
	ring.mesh = BuildingMeshBuilder._get_torus(2.9, 3.25)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0.0, 0.45, 0.0)
	ring.scale = Vector3(0.55, 1.0, 0.55)
	_fx_root.add_child(ring)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(1.45, 1.0, 1.45), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "position:y", 1.8 if celebrate_sparkles else 0.75, 0.55)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(ring.queue_free)

	if celebrate_sparkles:
		var spark_mat := BuildingMeshBuilder._mat(col, 0.0, 0.1, col, 2.4)
		for i in range(6):
			var ang: float = (float(i) / 6.0) * TAU
			var sp := MeshInstance3D.new()
			sp.mesh = BuildingMeshBuilder._get_unit_box()
			sp.material_override = spark_mat
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.scale = Vector3(0.26, 0.26, 0.26)
			sp.position = Vector3(cos(ang) * 1.4, roof_height * 0.65, sin(ang) * 1.4)
			_fx_root.add_child(sp)
			var stw := create_tween()
			stw.set_parallel(true)
			stw.tween_property(sp, "position", Vector3(cos(ang) * 3.4, roof_height + 2.2, sin(ang) * 3.4), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			stw.tween_property(sp, "scale", Vector3(0.01, 0.01, 0.01), 0.65)
			stw.chain().tween_callback(sp.queue_free)


func update_status_indicator(status_text: String) -> void:
	if _status_label == null:
		return
	if status_text == "Paused":
		_status_label.text = "PAUSED"
		_status_label.modulate = Color(0.58, 0.72, 0.88)
		_status_label.visible = true
	elif status_text.begins_with("Operating at Loss"):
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
	if AudioManager != null and not AudioManager.vfx_enabled:
		return
	var lbl := Label3D.new()
	lbl.text = FormatUtils.money_signed(amount)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	var is_big: bool = (amount >= 500.0)
	lbl.font_size = 46 if is_big else 38
	lbl.pixel_size = 0.015 if is_big else 0.013
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.02, 0.04, 0.09, 0.95)
	if is_big:
		lbl.modulate = Color(1.0, 0.88, 0.28, 1.0)
	else:
		lbl.modulate = Color(0.18, 0.98, 0.62, 1.0) if amount >= 0.0 else Color(1.0, 0.32, 0.42, 1.0)
	var start_pos := Vector3(randf_range(-0.6, 0.6), roof_height + 1.8, randf_range(-0.6, 0.6))
	lbl.position = start_pos
	_popups_root.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position", start_pos + Vector3(0.0, 3.4, 0.0), 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.45).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)


func _process(delta: float) -> void:
	if _holo_rotor != null:
		_holo_rotor.rotation.y += delta * 0.95
	if _activity_rotor != null:
		_activity_rotor.rotation.y += delta * 2.1
