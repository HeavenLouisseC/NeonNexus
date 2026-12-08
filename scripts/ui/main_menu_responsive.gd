extends Node

## Non-invasive responsive layout adapter for MainMenu (Portrait & Landscape + Safe Area).
## Attaches as a sibling node in main_menu.tscn so scripts/ui/main_menu.gd stays untouched.

var _menu_root: Control = null
var _shade: TextureRect = null
var _hero: PanelContainer = null
var _modal_root: Control = null
var _modal_panel: PanelContainer = null
var _modal_body: VBoxContainer = null
var _modal_wrapped: bool = false


func _ready() -> void:
	call_deferred("_bind_and_apply")


func _bind_and_apply() -> void:
	var main_menu: Node = get_parent()
	if main_menu == null:
		return
	for child in main_menu.get_children():
		if child is CanvasLayer:
			var mr := child.get_node_or_null("MenuRoot") as Control
			if mr != null:
				_menu_root = mr
				break
	if _menu_root == null:
		return

	_hero = _menu_root.get_node_or_null("HeroCard") as PanelContainer
	for c in _menu_root.get_children():
		if c is TextureRect and _shade == null:
			_shade = c
		elif c is Control and c != _hero and c != _shade and _modal_root == null:
			_modal_root = c

	if _modal_root != null:
		for mc in _modal_root.get_children():
			if mc is PanelContainer:
				_modal_panel = mc
				break
	if _modal_panel != null and not _modal_wrapped:
		_wrap_modal_body_in_scroll()

	if PlatformManager != null:
		if not PlatformManager.orientation_changed.is_connected(_on_orientation_changed):
			PlatformManager.orientation_changed.connect(_on_orientation_changed)
		if not PlatformManager.platform_profile_changed.is_connected(_apply_layout):
			PlatformManager.platform_profile_changed.connect(_apply_layout)
		if not PlatformManager.back_requested.is_connected(_on_back_requested):
			PlatformManager.back_requested.connect(_on_back_requested)

	_apply_layout()


func _wrap_modal_body_in_scroll() -> void:
	if _modal_panel.get_child_count() == 0:
		return
	var mvb := _modal_panel.get_child(0) as VBoxContainer
	if mvb == null or mvb.get_child_count() < 3:
		return
	var body := mvb.get_child(mvb.get_child_count() - 1) as VBoxContainer
	if body == null:
		return
	_modal_body = body
	mvb.remove_child(body)

	var scroll := ScrollContainer.new()
	scroll.name = "ResponsiveModalScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mvb.add_child(scroll)

	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	_modal_wrapped = true

	# Ensure dynamically added modal items wrap cleanly and get touch heights
	if _modal_root != null:
		_modal_root.visibility_changed.connect(_on_modal_visibility_changed)


func _on_modal_visibility_changed() -> void:
	if _modal_root != null and _modal_root.visible:
		call_deferred("_style_modal_contents")


func _style_modal_contents() -> void:
	if _modal_body == null:
		return
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	var touch_ui: bool = PlatformManager != null and PlatformManager.is_touch_ui_mode()
	for child in _modal_body.get_children():
		if child is Label:
			var l: Label = child
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif child is CheckButton:
			var cb: CheckButton = child
			cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if touch_ui or portrait:
		UITheme.apply_touch_targets_recursive(_modal_body, 44.0, true)


func _on_orientation_changed(_is_portrait: bool, _vp_size: Vector2) -> void:
	_apply_layout()


func _on_back_requested() -> void:
	if _modal_root != null and _modal_root.visible:
		AudioManager.play("click")
		_modal_root.visible = false


func _apply_layout() -> void:
	if _hero == null:
		return
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	var touch_ui: bool = PlatformManager != null and PlatformManager.is_touch_ui_mode()
	var vp: Vector2 = PlatformManager.get_viewport_size() if PlatformManager != null else Vector2(1600.0, 900.0)
	var insets: Dictionary = PlatformManager.get_safe_insets() if PlatformManager != null else {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var pad_l: float = float(insets.get("left", 0.0))
	var pad_t: float = float(insets.get("top", 0.0))
	var pad_r: float = float(insets.get("right", 0.0))
	var pad_b: float = float(insets.get("bottom", 0.0))

	if portrait:
		if _shade != null:
			_shade.anchor_right = 1.0
		_hero.anchor_left = 0.0
		_hero.anchor_right = 1.0
		_hero.anchor_top = 0.5
		_hero.anchor_bottom = 0.5
		_hero.offset_left = 14.0 + pad_l
		_hero.offset_right = -(14.0 + pad_r)
		var half_h: float = minf(268.0, (vp.y - pad_t - pad_b - 32.0) * 0.5)
		_hero.offset_top = -half_h
		_hero.offset_bottom = half_h
		UITheme.style_panel(_hero, Color(0.05, 0.08, 0.15, 0.90), UITheme.BORDER_GLOW, 14, 20, 20)
	else:
		if _shade != null:
			_shade.anchor_right = 0.54
		_hero.anchor_left = 0.0
		_hero.anchor_right = 0.0
		_hero.anchor_top = 0.5
		_hero.anchor_bottom = 0.5
		var card_w: float = minf(432.0, vp.x * 0.44)
		var left_m: float = (28.0 if vp.x < 1360.0 else 54.0) + pad_l
		var half_h_l: float = minf(236.0, (vp.y - pad_t - pad_b - 28.0) * 0.5)
		_hero.offset_left = left_m
		_hero.offset_right = left_m + card_w
		_hero.offset_top = -half_h_l
		_hero.offset_bottom = half_h_l
		UITheme.style_panel(_hero, Color(0.05, 0.08, 0.15, 0.90), UITheme.BORDER_GLOW, 14, 24 if vp.x < 1360.0 else 28, 20 if vp.x < 1360.0 else 26)

	# Adapt typography & touch targets inside HeroCard cleanly
	if _hero.get_child_count() > 0:
		var vb := _hero.get_child(0) as VBoxContainer
		if vb != null:
			for c in vb.get_children():
				if c is Label:
					var l: Label = c
					l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					if l.text == "NEON NEXUS":
						l.add_theme_font_size_override("font_size", 34 if portrait else 42)
					elif l.text == "BILLIONAIRE CITY":
						l.add_theme_font_size_override("font_size", 17 if portrait else 20)
				elif c is Button:
					var b: Button = c
					if touch_ui or portrait:
						b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 46.0)
				elif c is HBoxContainer:
					for sb in c.get_children():
						if sb is Button and (touch_ui or portrait):
							(sb as Button).custom_minimum_size.y = maxf((sb as Button).custom_minimum_size.y, 46.0)

	# Adapt Modal Panel bounds
	if _modal_panel != null:
		var max_mw: float = minf(500.0, vp.x - (24.0 + pad_l + pad_r))
		var max_mh: float = minf(560.0, vp.y - (36.0 + pad_t + pad_b))
		_modal_panel.anchor_left = 0.5
		_modal_panel.anchor_right = 0.5
		_modal_panel.anchor_top = 0.5
		_modal_panel.anchor_bottom = 0.5
		_modal_panel.offset_left = -max_mw * 0.5
		_modal_panel.offset_right = max_mw * 0.5
		_modal_panel.offset_top = -max_mh * 0.5
		_modal_panel.offset_bottom = max_mh * 0.5
	if _modal_root != null and _modal_root.visible:
		_style_modal_contents()
