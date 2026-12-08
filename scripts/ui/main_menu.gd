extends Node3D

## Commercial animated 3D Main Menu for NEON NEXUS: BILLIONAIRE CITY.
## Displays a live orbiting low-poly neon skyline behind a sleek cyber-finance title panel.

var _modal_root: Control
var _modal_title: Label
var _modal_body: VBoxContainer
var _continue_btn: Button
var _save_meta_lbl: Label


func _ready() -> void:
	GameState.session_active = false
	_build_menu_ui()


func _build_menu_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var root := Control.new()
	root.name = "MenuRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# Smooth left gradient vignette for ultra-clean title readability over the 3D city
	var shade := TextureRect.new()
	shade.anchor_left = 0.0
	shade.anchor_top = 0.0
	shade.anchor_right = 0.54
	shade.anchor_bottom = 1.0
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.03, 0.05, 0.10, 0.88), Color(0.03, 0.05, 0.10, 0.55), Color(0.03, 0.05, 0.10, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	shade.texture = gtex
	root.add_child(shade)

	# Main Hero Card (Left Center)
	var hero := PanelContainer.new()
	hero.name = "HeroCard"
	hero.anchor_left = 0.0
	hero.anchor_top = 0.5
	hero.anchor_bottom = 0.5
	hero.offset_left = 54.0
	hero.offset_right = 486.0
	hero.offset_top = -236.0
	hero.offset_bottom = 236.0
	UITheme.style_panel(hero, Color(0.05, 0.08, 0.15, 0.90), UITheme.BORDER_GLOW, 14, 28, 26)
	root.add_child(hero)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	hero.add_child(vb)

	vb.add_child(UITheme.make_badge("TYCOON  •  CITY BUILDER  •  ECONOMIC SIM", UITheme.CYAN))
	vb.add_child(UITheme.make_label("NEON NEXUS", 42, UITheme.CYAN))
	vb.add_child(UITheme.make_label("BILLIONAIRE CITY", 20, UITheme.GOLD))

	var tag := UITheme.make_label("Start with a single downtown plot and transform a modest storefront into a multi-district corporate superpower.", 13, UITheme.TEXT_DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tag)
	vb.add_child(UITheme.make_divider())

	# Continue Game Button (with live save metadata)
	var latest: String = SaveManager.get_latest_save_path()
	var meta: Dictionary = SaveManager.get_save_metadata(latest) if not latest.is_empty() else {}
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.text = "Continue Empire"
	_continue_btn.custom_minimum_size = Vector2(0, 44)
	_continue_btn.disabled = meta.is_empty()
	UITheme.style_button(_continue_btn, UITheme.EMERALD, true, 16)
	_continue_btn.pressed.connect(_on_continue_pressed)
	vb.add_child(_continue_btn)

	_save_meta_lbl = UITheme.make_label(
		"Saved: Day %d  •  %s  •  %d Businesses" % [int(meta["day"]), FormatUtils.money(float(meta["cash"])), int(meta["buildings_count"])] if not meta.is_empty() else "No saved empire found yet",
		11, UITheme.EMERALD if not meta.is_empty() else UITheme.TEXT_DIM
	)
	vb.add_child(_save_meta_lbl)

	var new_btn := Button.new()
	new_btn.name = "NewGameButton"
	new_btn.text = "New Empire"
	new_btn.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(new_btn, UITheme.CYAN, true, 16)
	new_btn.pressed.connect(_on_new_game_pressed)
	vb.add_child(new_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var set_btn := Button.new()
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(0, 38)
	set_btn.text = "Settings"
	UITheme.style_button(set_btn, UITheme.CYAN, false, 13)
	set_btn.pressed.connect(_open_settings_modal)
	row.add_child(set_btn)

	var cred_btn := Button.new()
	cred_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cred_btn.custom_minimum_size = Vector2(0, 38)
	cred_btn.text = "Controls & Credits"
	UITheme.style_button(cred_btn, UITheme.PURPLE, false, 13)
	cred_btn.pressed.connect(_open_credits_modal)
	row.add_child(cred_btn)
	vb.add_child(row)

	var quit_btn := Button.new()
	quit_btn.text = "Quit Game"
	quit_btn.custom_minimum_size = Vector2(0, 36)
	UITheme.style_button(quit_btn, UITheme.ROSE, false, 13)
	quit_btn.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit_btn)

	var ver := UITheme.make_label("v1.0  •  Godot 4.7  •  Procedural Low-Poly 3D Engine", 10, UITheme.TEXT_DIM)
	vb.add_child(ver)

	# Modal Overlay Container (Settings / Credits)
	_modal_root = Control.new()
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.visible = false
	root.add_child(_modal_root)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.65)
	_modal_root.add_child(dim)

	var mpanel := PanelContainer.new()
	mpanel.anchor_left = 0.5
	mpanel.anchor_right = 0.5
	mpanel.anchor_top = 0.5
	mpanel.anchor_bottom = 0.5
	mpanel.offset_left = -250.0
	mpanel.offset_right = 250.0
	mpanel.offset_top = -275.0
	mpanel.offset_bottom = 275.0
	UITheme.style_panel(mpanel, UITheme.BG_PANEL, UITheme.BORDER_GLOW, 12, 22, 18)
	_modal_root.add_child(mpanel)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 10)
	mpanel.add_child(mvb)

	var mhdr := HBoxContainer.new()
	_modal_title = UITheme.make_label("SETTINGS", 18, UITheme.CYAN)
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mhdr.add_child(_modal_title)
	var mclose := Button.new()
	mclose.text = "Close"
	UITheme.style_button(mclose, UITheme.ROSE, false, 12)
	mclose.pressed.connect(func():
		AudioManager.play("click")
		_modal_root.visible = false
	)
	mhdr.add_child(mclose)
	mvb.add_child(mhdr)
	mvb.add_child(UITheme.make_divider())

	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 8)
	mvb.add_child(_modal_body)


func _on_continue_pressed() -> void:
	AudioManager.play("menu_transition")
	if SaveManager.load_game():
		get_tree().change_scene_to_file("res://scenes/main/game_main.tscn")


func _on_new_game_pressed() -> void:
	AudioManager.play("menu_transition")
	GameState.new_game(true)
	get_tree().change_scene_to_file("res://scenes/main/game_main.tscn")


func _clear_modal() -> void:
	for c in _modal_body.get_children():
		c.queue_free()


func _open_settings_modal() -> void:
	AudioManager.play("click")
	_clear_modal()
	_modal_title.text = "SETTINGS"

	var auto_chk := CheckButton.new()
	auto_chk.text = "Autosave every 5 game days"
	auto_chk.button_pressed = AudioManager.autosave_enabled
	auto_chk.toggled.connect(func(v: bool):
		AudioManager.autosave_enabled = v
		AudioManager.save_settings()
	)
	_modal_body.add_child(auto_chk)

	var dn_chk := CheckButton.new()
	dn_chk.text = "Dynamic Day / Night Lighting Cycle"
	dn_chk.button_pressed = AudioManager.day_night_enabled
	dn_chk.toggled.connect(func(v: bool):
		AudioManager.day_night_enabled = v
		AudioManager.save_settings()
	)
	_modal_body.add_child(dn_chk)

	var vfx_chk := CheckButton.new()
	vfx_chk.text = "Visual Effects & Animations"
	vfx_chk.button_pressed = AudioManager.vfx_enabled
	vfx_chk.toggled.connect(func(v: bool):
		AudioManager.vfx_enabled = v
		AudioManager.save_settings()
	)
	_modal_body.add_child(vfx_chk)

	_modal_body.add_child(UITheme.make_label("Living City Density", 12, UITheme.CYAN))
	var dhb := HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 6)
	var dlabels: Array[String] = ["Low", "Medium", "High"]
	for di in range(3):
		var db := Button.new()
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.text = dlabels[di]
		UITheme.style_button(db, UITheme.CYAN, AudioManager.env_density == di, 12)
		var cap_di: int = di
		db.pressed.connect(func():
			AudioManager.env_density = cap_di
			AudioManager.play("click")
			AudioManager.save_settings()
			_open_settings_modal()
		)
		dhb.add_child(db)
	_modal_body.add_child(dhb)

	var mv_lbl := UITheme.make_label("Master Volume: %d%%" % int(round(AudioManager.master_volume * 100.0)), 12, UITheme.TEXT_DIM)
	_modal_body.add_child(mv_lbl)
	var mv := HSlider.new()
	mv.min_value = 0.0
	mv.max_value = 1.0
	mv.step = 0.05
	mv.value = AudioManager.master_volume
	mv.value_changed.connect(func(v: float):
		AudioManager.master_volume = v
		mv_lbl.text = "Master Volume: %d%%" % int(round(v * 100.0))
		AudioManager.save_settings()
	)
	_modal_body.add_child(mv)

	var mus_lbl := UITheme.make_label("Music Volume: %d%%" % int(round(AudioManager.music_volume * 100.0)), 12, UITheme.TEXT_DIM)
	_modal_body.add_child(mus_lbl)
	var mus := HSlider.new()
	mus.min_value = 0.0
	mus.max_value = 1.0
	mus.step = 0.05
	mus.value = AudioManager.music_volume
	mus.value_changed.connect(func(v: float):
		AudioManager.music_volume = v
		mus_lbl.text = "Music Volume: %d%%" % int(round(v * 100.0))
		AudioManager.save_settings()
	)
	_modal_body.add_child(mus)

	var sfx_lbl := UITheme.make_label("SFX Volume: %d%%" % int(round(AudioManager.sfx_volume * 100.0)), 12, UITheme.TEXT_DIM)
	_modal_body.add_child(sfx_lbl)
	var sv := HSlider.new()
	sv.min_value = 0.0
	sv.max_value = 1.0
	sv.step = 0.05
	sv.value = AudioManager.sfx_volume
	sv.value_changed.connect(func(v: float):
		AudioManager.sfx_volume = v
		sfx_lbl.text = "SFX Volume: %d%%" % int(round(v * 100.0))
		AudioManager.save_settings()
	)
	_modal_body.add_child(sv)

	var amb_lbl := UITheme.make_label("City Ambience Volume: %d%%" % int(round(AudioManager.ambient_volume * 100.0)), 12, UITheme.TEXT_DIM)
	_modal_body.add_child(amb_lbl)
	var av := HSlider.new()
	av.min_value = 0.0
	av.max_value = 1.0
	av.step = 0.05
	av.value = AudioManager.ambient_volume
	av.value_changed.connect(func(v: float):
		AudioManager.ambient_volume = v
		amb_lbl.text = "City Ambience Volume: %d%%" % int(round(v * 100.0))
		AudioManager.save_settings()
	)
	_modal_body.add_child(av)

	var cs_lbl := UITheme.make_label("Camera Sensitivity: %.1fx" % AudioManager.camera_sensitivity, 12, UITheme.TEXT_DIM)
	_modal_body.add_child(cs_lbl)
	var cs := HSlider.new()
	cs.min_value = 0.5
	cs.max_value = 2.0
	cs.step = 0.1
	cs.value = AudioManager.camera_sensitivity
	cs.value_changed.connect(func(v: float):
		AudioManager.camera_sensitivity = v
		cs_lbl.text = "Camera Sensitivity: %.1fx" % v
		AudioManager.save_settings()
	)
	_modal_body.add_child(cs)
	_modal_root.visible = true


func _open_credits_modal() -> void:
	AudioManager.play("click")
	_clear_modal()
	_modal_title.text = "CONTROLS & CREDITS"
	var lines: Array[String] = [
		"CAMERA & NAVIGATION:",
		"  • W A S D / Arrows / Right-Drag: Pan across city",
		"  • Q / E: Rotate isometric camera smoothly",
		"  • Mouse Wheel: Zoom in and out",
		"  • R: Reset camera to Neon Quarter",
		"",
		"SIMULATION & BUILDING:",
		"  • Left-Click Plot: Select, buy land, inspect, or construct",
		"  • Right-Click / Esc: Cancel placement or close drawer",
		"  • Space / 1 / 2 / 3: Pause & Simulation speeds (1x / 2x / 4x)",
		"",
		"CREDITS:",
		"  NEON NEXUS: BILLIONAIRE CITY",
		"  Built with Godot 4.7 & Godot MCP Toolkit by NPGameDev",
		"  100% Procedural Low-Poly 3D Architecture & Synthesized SFX",
	]
	for line in lines:
		var is_hdr: bool = line.ends_with(":")
		_modal_body.add_child(UITheme.make_label(line, 12 if is_hdr else 11, UITheme.CYAN if is_hdr else UITheme.TEXT_MAIN))
	_modal_root.visible = true
