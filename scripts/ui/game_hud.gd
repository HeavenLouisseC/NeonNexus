class_name GameHUD
extends CanvasLayer

## Cross-platform responsive management HUD for NEON NEXUS: BILLIONAIRE CITY.
## Adapts cleanly between Windows PC Desktop, Mobile Landscape, and Mobile Portrait
## while driving the exact same GameState / EconomyManager / ProgressionManager actions.

signal focus_world_requested(world_pos: Vector3)
signal return_to_menu_requested()
signal placement_confirm_requested()
signal placement_cancel_requested()
signal camera_rotate_requested(delta_yaw: float)
signal camera_reset_requested()

# Desktop/Landscape Top Bar widgets
var _top_bar: PanelContainer
var _desktop_top_hb: HBoxContainer
var _cash_lbl: Label
var _rev_lbl: Label
var _exp_lbl: Label
var _net_lbl: Label
var _staff_lbl: Label
var _pop_lbl: Label
var _rp_lbl: Label
var _stage_lbl: Label
var _clock_lbl: Label
var _event_btn: Button
var _quick_save_btn: Button
var _speed_buttons: Dictionary = {}

# Portrait Compact 2-Row Top HUD widgets
var _portrait_top_vb: VBoxContainer
var _p_stage_badge: PanelContainer
var _p_stage_lbl: Label
var _p_cash_lbl: Label
var _p_net_lbl: Label
var _p_speed_btn: Button
var _p_save_btn: Button
var _p_clock_lbl: Label
var _p_staff_lbl: Label
var _p_pop_lbl: Label
var _p_rp_lbl: Label
var _p_event_btn: Button

# Dock & Shared Panels
var _dock: PanelContainer
var _dock_scroll: ScrollContainer
var _dock_hb: HBoxContainer
var _dock_buttons: Dictionary = {}

var _placement_banner: PanelContainer
var _placement_box: BoxContainer
var _placement_btn_row: HBoxContainer
var _placement_lbl: Label
var _placement_confirm_btn: Button
var _placement_cancel_btn: Button
var _has_valid_preview: bool = false

var _touch_cam_bar: PanelContainer
var _onboarding_card: PanelContainer
var _onboarding_list: VBoxContainer
var _celebration_banner: PanelContainer
var _celebration_kicker: Label
var _celebration_title: Label
var _celebration_desc: Label
var _celebration_tween: Tween

var inspector_panel: InspectorPanel
var management_panels: ManagementPanels
var toast_manager: ToastManager

var _last_top_bar_bottom: float = 66.0
var _last_dock_height: float = 62.0


func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_signals()
	_apply_responsive_layout()
	_refresh_hud()
	_refresh_onboarding()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# === 1. TOP HUD BAR (Adapts between Desktop Single-Row and Portrait 2-Row) ===
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_left = 12.0
	_top_bar.offset_top = 10.0
	_top_bar.offset_right = -12.0
	_top_bar.offset_bottom = 66.0
	UITheme.style_panel(_top_bar, UITheme.BG_DEEP, UITheme.BORDER_GLOW, 10, 14, 6)
	root.add_child(_top_bar)

	var top_container := VBoxContainer.new()
	top_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_container.add_theme_constant_override("separation", 4)
	_top_bar.add_child(top_container)

	# --- 1A. Landscape / Desktop Single Row ---
	_desktop_top_hb = HBoxContainer.new()
	_desktop_top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desktop_top_hb.add_theme_constant_override("separation", 14)
	top_container.add_child(_desktop_top_hb)

	var brand_vb := VBoxContainer.new()
	brand_vb.add_theme_constant_override("separation", 0)
	brand_vb.add_child(UITheme.make_label("NEON NEXUS", 15, UITheme.CYAN))
	_stage_lbl = UITheme.make_label("Stage 1: Startup Entrepreneur", 10, UITheme.TEXT_DIM)
	brand_vb.add_child(_stage_lbl)
	_desktop_top_hb.add_child(brand_vb)

	_cash_lbl = _add_stat_pill(_desktop_top_hb, "CASH", "$18,000", UITheme.GOLD, 16)
	_rev_lbl = _add_stat_pill(_desktop_top_hb, "INCOME/D", "$0", UITheme.CYAN, 13)
	_exp_lbl = _add_stat_pill(_desktop_top_hb, "EXPENSE/D", "$0", UITheme.ROSE, 13)
	_net_lbl = _add_stat_pill(_desktop_top_hb, "NET PROFIT/D", "$0", UITheme.EMERALD, 14)
	_staff_lbl = _add_stat_pill(_desktop_top_hb, "WORKFORCE", "0/12", UITheme.TEXT_MAIN, 13)
	_pop_lbl = _add_stat_pill(_desktop_top_hb, "POPULATION", "450", UITheme.EMERALD, 13)
	_rp_lbl = _add_stat_pill(_desktop_top_hb, "RESEARCH", "25 RP", UITheme.PURPLE, 13)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desktop_top_hb.add_child(spacer)

	_event_btn = Button.new()
	_event_btn.name = "EventPill"
	_event_btn.visible = false
	_event_btn.custom_minimum_size = Vector2(0, 28)
	UITheme.style_button(_event_btn, UITheme.PURPLE, true, 11)
	_event_btn.pressed.connect(func(): _open_dock_tab("overview"))
	_desktop_top_hb.add_child(_event_btn)

	var clock_vb := VBoxContainer.new()
	clock_vb.add_theme_constant_override("separation", 0)
	clock_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_clock_lbl = UITheme.make_label("Day 1  •  08:00", 13, UITheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	clock_vb.add_child(_clock_lbl)
	_desktop_top_hb.add_child(clock_vb)

	var spd_hb := HBoxContainer.new()
	spd_hb.add_theme_constant_override("separation", 4)
	var speeds: Array[Dictionary] = [
		{"spd": 0, "label": "||"},
		{"spd": 1, "label": "1x"},
		{"spd": 2, "label": "2x"},
		{"spd": 3, "label": "4x"},
	]
	for sp in speeds:
		var btn := Button.new()
		btn.text = sp["label"]
		btn.custom_minimum_size = Vector2(34, 30)
		var cap_s: int = int(sp["spd"])
		btn.pressed.connect(func():
			AudioManager.play("click")
			GameState.set_sim_speed(cap_s)
		)
		_speed_buttons[cap_s] = btn
		spd_hb.add_child(btn)
	_desktop_top_hb.add_child(spd_hb)

	_quick_save_btn = Button.new()
	_quick_save_btn.text = "Save"
	_quick_save_btn.custom_minimum_size = Vector2(56, 30)
	UITheme.style_button(_quick_save_btn, UITheme.EMERALD, false, 12)
	_quick_save_btn.pressed.connect(func(): SaveManager.save_game())
	_desktop_top_hb.add_child(_quick_save_btn)

	# --- 1B. Portrait Purpose-Built 2-Row Compact Mobile HUD ---
	_portrait_top_vb = VBoxContainer.new()
	_portrait_top_vb.name = "PortraitTopBox"
	_portrait_top_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portrait_top_vb.add_theme_constant_override("separation", 4)
	_portrait_top_vb.visible = false
	top_container.add_child(_portrait_top_vb)

	var p_row1 := HBoxContainer.new()
	p_row1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row1.add_theme_constant_override("separation", 8)
	_portrait_top_vb.add_child(p_row1)

	_p_stage_badge = PanelContainer.new()
	_p_stage_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_panel(_p_stage_badge, Color(0.05, 0.14, 0.22, 0.96), UITheme.CYAN, 6, 7, 4)
	_p_stage_lbl = UITheme.make_label("S1", 12, UITheme.CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_p_stage_badge.add_child(_p_stage_lbl)
	p_row1.add_child(_p_stage_badge)

	_p_cash_lbl = _add_stat_pill(p_row1, "CASH", "$18,000", UITheme.GOLD, 15)
	_p_net_lbl = _add_stat_pill(p_row1, "NET/D", "$0", UITheme.EMERALD, 13)

	var p_sp := Control.new()
	p_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row1.add_child(p_sp)

	_p_speed_btn = Button.new()
	_p_speed_btn.name = "PortraitSpeedBtn"
	_p_speed_btn.text = "1x"
	_p_speed_btn.custom_minimum_size = Vector2(48, 44)
	UITheme.style_button(_p_speed_btn, UITheme.CYAN, true, 13)
	_p_speed_btn.pressed.connect(_cycle_sim_speed)
	p_row1.add_child(_p_speed_btn)

	_p_save_btn = Button.new()
	_p_save_btn.name = "PortraitSaveBtn"
	_p_save_btn.text = "Save"
	_p_save_btn.custom_minimum_size = Vector2(56, 44)
	UITheme.style_button(_p_save_btn, UITheme.EMERALD, false, 12)
	_p_save_btn.pressed.connect(func(): SaveManager.save_game())
	p_row1.add_child(_p_save_btn)

	_portrait_top_vb.add_child(UITheme.make_divider())

	var p_row2 := HBoxContainer.new()
	p_row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row2.add_theme_constant_override("separation", 8)
	_portrait_top_vb.add_child(p_row2)

	_p_clock_lbl = UITheme.make_label("D1 08:00", 11, UITheme.TEXT_MAIN)
	p_row2.add_child(_p_clock_lbl)
	_p_staff_lbl = UITheme.make_label("Staff 0/12", 11, UITheme.TEXT_DIM)
	p_row2.add_child(_p_staff_lbl)
	_p_pop_lbl = UITheme.make_label("Pop 450", 11, UITheme.EMERALD)
	p_row2.add_child(_p_pop_lbl)
	_p_rp_lbl = UITheme.make_label("25 RP", 11, UITheme.PURPLE)
	p_row2.add_child(_p_rp_lbl)

	var p_sp2 := Control.new()
	p_sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row2.add_child(p_sp2)

	_p_event_btn = Button.new()
	_p_event_btn.name = "PortraitEventPill"
	_p_event_btn.visible = false
	_p_event_btn.custom_minimum_size = Vector2(64, 28)
	UITheme.style_button(_p_event_btn, UITheme.PURPLE, true, 10)
	_p_event_btn.pressed.connect(func(): _open_dock_tab("overview"))
	p_row2.add_child(_p_event_btn)

	# === 2. PLACEMENT MODE BANNER (With Touch Confirm Build + Cancel) ===
	_placement_banner = PanelContainer.new()
	_placement_banner.name = "PlacementBanner"
	_placement_banner.anchor_left = 0.5
	_placement_banner.anchor_right = 0.5
	_placement_banner.anchor_top = 0.0
	_placement_banner.offset_left = -300.0
	_placement_banner.offset_right = 300.0
	_placement_banner.offset_top = 74.0
	_placement_banner.offset_bottom = 122.0
	_placement_banner.visible = false
	UITheme.style_panel(_placement_banner, Color(0.05, 0.16, 0.22, 0.96), UITheme.EMERALD, 8, 12, 8)
	_placement_box = VBoxContainer.new()
	_placement_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_placement_box.add_theme_constant_override("separation", 6)
	_placement_banner.add_child(_placement_box)

	_placement_lbl = UITheme.make_label("Placing Business...", 13, UITheme.EMERALD)
	_placement_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_placement_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_placement_box.add_child(_placement_lbl)

	_placement_btn_row = HBoxContainer.new()
	_placement_btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_placement_btn_row.add_theme_constant_override("separation", 8)
	_placement_box.add_child(_placement_btn_row)

	_placement_confirm_btn = Button.new()
	_placement_confirm_btn.name = "ConfirmBuildButton"
	_placement_confirm_btn.text = "Confirm Build"
	_placement_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_placement_confirm_btn.visible = false
	_placement_confirm_btn.disabled = true
	UITheme.style_button(_placement_confirm_btn, UITheme.EMERALD, true, 12)
	_placement_confirm_btn.pressed.connect(func(): placement_confirm_requested.emit())
	_placement_btn_row.add_child(_placement_confirm_btn)

	_placement_cancel_btn = Button.new()
	_placement_cancel_btn.name = "CancelBuildButton"
	_placement_cancel_btn.text = "Cancel [Esc]"
	UITheme.style_button(_placement_cancel_btn, UITheme.ROSE, false, 12)
	_placement_cancel_btn.pressed.connect(func():
		placement_cancel_requested.emit()
		AudioManager.play("click")
		GameState.set_placement_mode("")
	)
	_placement_btn_row.add_child(_placement_cancel_btn)
	root.add_child(_placement_banner)

	# === 3. MANAGEMENT DRAWER ===
	management_panels = ManagementPanels.new()
	management_panels.name = "ManagementPanels"
	management_panels.focus_world_requested.connect(func(p: Vector3): focus_world_requested.emit(p))
	management_panels.return_to_menu_requested.connect(func(): return_to_menu_requested.emit())
	management_panels.panel_closed.connect(func():
		_update_dock_highlights()
		_refresh_onboarding()
		_update_touch_cam_visibility()
	)
	root.add_child(management_panels)

	# === 4. BUILDING / PLOT INSPECTOR (Side Panel in Landscape, Bottom Sheet in Portrait) ===
	inspector_panel = InspectorPanel.new()
	inspector_panel.name = "InspectorPanel"
	inspector_panel.open_construction_requested.connect(func(): _open_dock_tab("construction"))
	root.add_child(inspector_panel)

	# === 5. TOAST NOTIFICATIONS ===
	toast_manager = ToastManager.new()
	toast_manager.name = "ToastManager"
	toast_manager.anchor_left = 0.5
	toast_manager.anchor_right = 0.5
	toast_manager.anchor_top = 0.0
	toast_manager.offset_left = -180.0
	toast_manager.offset_right = 180.0
	toast_manager.offset_top = 74.0
	root.add_child(toast_manager)

	# === 6. ONBOARDING QUICK-START CARD ===
	_onboarding_card = PanelContainer.new()
	_onboarding_card.name = "OnboardingCard"
	_onboarding_card.anchor_left = 0.0
	_onboarding_card.anchor_top = 1.0
	_onboarding_card.anchor_bottom = 1.0
	_onboarding_card.offset_left = 14.0
	_onboarding_card.offset_top = -196.0
	_onboarding_card.offset_right = 318.0
	_onboarding_card.offset_bottom = -74.0
	UITheme.style_panel(_onboarding_card, Color(0.05, 0.10, 0.18, 0.92), UITheme.CYAN, 9, 12, 10)
	var ovb := VBoxContainer.new()
	ovb.add_theme_constant_override("separation", 5)
	_onboarding_card.add_child(ovb)
	var ohb := HBoxContainer.new()
	var ot := UITheme.make_label("FOUNDER'S QUICK-START", 12, UITheme.CYAN)
	ot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ohb.add_child(ot)
	var odism := Button.new()
	odism.text = "Hide"
	UITheme.style_button(odism, UITheme.TEXT_DIM, false, 10)
	odism.pressed.connect(func():
		GameState.onboarding_dismissed = true
		_onboarding_card.visible = false
	)
	ohb.add_child(odism)
	ovb.add_child(ohb)
	_onboarding_list = VBoxContainer.new()
	_onboarding_list.add_theme_constant_override("separation", 3)
	ovb.add_child(_onboarding_list)
	root.add_child(_onboarding_card)

	# === 6B. ANIMATED ACHIEVEMENT / STAGE CELEBRATION BANNER ===
	_celebration_banner = PanelContainer.new()
	_celebration_banner.name = "CelebrationBanner"
	_celebration_banner.anchor_left = 0.5
	_celebration_banner.anchor_right = 0.5
	_celebration_banner.anchor_top = 0.0
	_celebration_banner.offset_left = -225.0
	_celebration_banner.offset_right = 225.0
	_celebration_banner.offset_top = 74.0
	_celebration_banner.offset_bottom = 148.0
	_celebration_banner.visible = false
	_celebration_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.style_panel(_celebration_banner, Color(0.10, 0.08, 0.04, 0.96), UITheme.GOLD, 10, 16, 10)
	var cvb := VBoxContainer.new()
	cvb.alignment = BoxContainer.ALIGNMENT_CENTER
	cvb.add_theme_constant_override("separation", 2)
	cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_celebration_banner.add_child(cvb)
	_celebration_kicker = UITheme.make_label("ACHIEVEMENT UNLOCKED", 10, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_celebration_title = UITheme.make_label("", 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_celebration_desc = UITheme.make_label("", 11, UITheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	for clbl in [_celebration_kicker, _celebration_title, _celebration_desc]:
		clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(clbl)
	root.add_child(_celebration_banner)

	# === 6C. COMPACT TOUCH CAMERA CONTROLS (Visible Only on Touch / Mobile UI Mode) ===
	_touch_cam_bar = PanelContainer.new()
	_touch_cam_bar.name = "TouchCameraBar"
	_touch_cam_bar.visible = false
	UITheme.style_panel(_touch_cam_bar, Color(0.04, 0.07, 0.13, 0.88), UITheme.BORDER_SUBTLE, 10, 6, 6)
	var cam_hb := HBoxContainer.new()
	cam_hb.add_theme_constant_override("separation", 6)
	_touch_cam_bar.add_child(cam_hb)

	var rot_l := Button.new()
	rot_l.text = "Rot L"
	rot_l.custom_minimum_size = Vector2(52, 44)
	UITheme.style_button(rot_l, UITheme.CYAN, false, 11)
	rot_l.pressed.connect(func():
		AudioManager.play("click")
		camera_rotate_requested.emit(0.55)
	)
	cam_hb.add_child(rot_l)

	var rot_r := Button.new()
	rot_r.text = "Rot R"
	rot_r.custom_minimum_size = Vector2(52, 44)
	UITheme.style_button(rot_r, UITheme.CYAN, false, 11)
	rot_r.pressed.connect(func():
		AudioManager.play("click")
		camera_rotate_requested.emit(-0.55)
	)
	cam_hb.add_child(rot_r)

	var rst_b := Button.new()
	rst_b.text = "Reset"
	rst_b.custom_minimum_size = Vector2(52, 44)
	UITheme.style_button(rst_b, UITheme.GOLD, false, 11)
	rst_b.pressed.connect(func():
		AudioManager.play("click")
		camera_reset_requested.emit()
	)
	cam_hb.add_child(rst_b)
	root.add_child(_touch_cam_bar)

	# === 7. BOTTOM NAVIGATION DOCK (Scrollable on Compact/Portrait, Centered on Desktop) ===
	_dock = PanelContainer.new()
	_dock.name = "BottomDock"
	UITheme.style_panel(_dock, UITheme.BG_DEEP, UITheme.BORDER_GLOW, 12, 10, 6)
	root.add_child(_dock)

	_dock_scroll = ScrollContainer.new()
	_dock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_dock_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dock_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dock.add_child(_dock_scroll)

	_dock_hb = HBoxContainer.new()
	_dock_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_dock_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dock_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dock_hb.add_theme_constant_override("separation", 6)
	_dock_scroll.add_child(_dock_hb)

	var tabs: Array[Dictionary] = [
		{"id": "overview", "label": "Overview", "col": UITheme.CYAN},
		{"id": "construction", "label": "Build", "col": UITheme.EMERALD},
		{"id": "businesses", "label": "Businesses", "col": UITheme.CYAN},
		{"id": "employees", "label": "Employees", "col": UITheme.AMBER},
		{"id": "economy", "label": "Economy", "col": UITheme.GOLD},
		{"id": "research", "label": "Research", "col": UITheme.PURPLE},
		{"id": "objectives", "label": "Objectives", "col": UITheme.GOLD},
		{"id": "statistics", "label": "Stats", "col": UITheme.CYAN},
		{"id": "settings", "label": "Settings", "col": UITheme.TEXT_DIM},
	]
	for t in tabs:
		var btn := Button.new()
		btn.text = t["label"]
		btn.custom_minimum_size = Vector2(92, 36)
		UITheme.style_button(btn, t["col"], false, 12)
		var cap_tid: String = str(t["id"])
		btn.pressed.connect(func(): _open_dock_tab(cap_tid))
		_dock_buttons[cap_tid] = {"btn": btn, "col": t["col"], "base_label": t["label"]}
		_dock_hb.add_child(btn)


func _add_stat_pill(parent: Node, title: String, initial_val: String, val_col: Color, val_sz: int) -> Label:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(UITheme.make_label(title, 9, UITheme.TEXT_DIM))
	var vl := UITheme.make_label(initial_val, val_sz, val_col)
	vb.add_child(vl)
	parent.add_child(vb)
	return vl


func _cycle_sim_speed() -> void:
	AudioManager.play("click")
	var next_spd: int = (GameState.sim_speed + 1) % 4
	GameState.set_sim_speed(next_spd)


func _apply_responsive_layout() -> void:
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	var touch_ui: bool = PlatformManager != null and PlatformManager.is_touch_ui_mode()
	var vp: Vector2 = PlatformManager.get_viewport_size() if PlatformManager != null else Vector2(1600.0, 900.0)
	var insets: Dictionary = PlatformManager.get_safe_insets() if PlatformManager != null else {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var pad_l: float = float(insets.get("left", 0.0))
	var pad_t: float = float(insets.get("top", 0.0))
	var pad_r: float = float(insets.get("right", 0.0))
	var pad_b: float = float(insets.get("bottom", 0.0))

	# 1. Top Bar
	_desktop_top_hb.visible = not portrait
	_portrait_top_vb.visible = portrait
	if portrait:
		UITheme.style_panel(_top_bar, UITheme.BG_DEEP, UITheme.BORDER_GLOW, 10, 10, 6)
		_top_bar.offset_left = 8.0 + pad_l
		_top_bar.offset_right = -(8.0 + pad_r)
		_top_bar.offset_top = 6.0 + pad_t
		_top_bar.offset_bottom = 98.0 + pad_t
		_last_top_bar_bottom = 98.0 + pad_t
	else:
		var compact_land: bool = vp.x < 1420.0
		UITheme.style_panel(_top_bar, UITheme.BG_DEEP, UITheme.BORDER_GLOW, 10, 10 if compact_land else 14, 6)
		_desktop_top_hb.add_theme_constant_override("separation", 8 if compact_land else 14)
		var btn_h: float = 40.0 if touch_ui else 30.0
		for sp_k in _speed_buttons:
			var sb: Button = _speed_buttons[sp_k]
			sb.custom_minimum_size = Vector2(36.0 if touch_ui else 34.0, btn_h)
		if _quick_save_btn != null:
			_quick_save_btn.custom_minimum_size = Vector2(60.0 if touch_ui else 56.0, btn_h)
		var bar_h: float = 64.0 if touch_ui else 56.0
		_top_bar.offset_left = 12.0 + pad_l
		_top_bar.offset_right = -(12.0 + pad_r)
		_top_bar.offset_top = 8.0 + pad_t
		_top_bar.offset_bottom = 8.0 + pad_t + bar_h
		_last_top_bar_bottom = _top_bar.offset_bottom

	# 2. Bottom Dock
	var dock_h: float = 62.0 if (portrait or touch_ui) else 52.0
	_last_dock_height = dock_h + pad_b + 8.0
	_dock.anchor_top = 1.0
	_dock.anchor_bottom = 1.0
	_dock.offset_bottom = -(8.0 + pad_b)
	_dock.offset_top = _dock.offset_bottom - dock_h
	if portrait:
		_dock.anchor_left = 0.0
		_dock.anchor_right = 1.0
		_dock.offset_left = 8.0 + pad_l
		_dock.offset_right = -(8.0 + pad_r)
		_dock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_dock_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
		for tid in _dock_buttons:
			(_dock_buttons[tid]["btn"] as Button).custom_minimum_size = Vector2(88, 46)
	else:
		var max_dock_w: float = minf(930.0, vp.x - (24.0 + pad_l + pad_r))
		var half_w: float = max_dock_w * 0.5
		_dock.anchor_left = 0.5
		_dock.anchor_right = 0.5
		_dock.offset_left = -half_w
		_dock.offset_right = half_w
		_dock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if max_dock_w < 900.0 else ScrollContainer.SCROLL_MODE_DISABLED
		_dock_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		var btn_h_dock: float = 44.0 if touch_ui else 36.0
		var btn_w_dock: float = 88.0 if vp.x < 1340.0 else 92.0
		for tid in _dock_buttons:
			(_dock_buttons[tid]["btn"] as Button).custom_minimum_size = Vector2(btn_w_dock, btn_h_dock)

	# 3. Management Drawer
	if portrait:
		management_panels.anchor_left = 0.0
		management_panels.anchor_right = 1.0
		management_panels.anchor_top = 0.0
		management_panels.anchor_bottom = 1.0
		management_panels.offset_left = 8.0 + pad_l
		management_panels.offset_right = -(8.0 + pad_r)
		management_panels.offset_top = _last_top_bar_bottom + 8.0
		management_panels.offset_bottom = -(_last_dock_height + 6.0)
	else:
		var drawer_w: float = minf(560.0, vp.x * 0.44)
		management_panels.anchor_left = 0.0
		management_panels.anchor_right = 0.0
		management_panels.anchor_top = 0.0
		management_panels.anchor_bottom = 1.0
		management_panels.offset_left = 12.0 + pad_l
		management_panels.offset_right = 12.0 + pad_l + drawer_w
		management_panels.offset_top = _last_top_bar_bottom + 10.0
		management_panels.offset_bottom = -(_last_dock_height + 8.0)

	# 4. Inspector Panel (Side Panel in Landscape, Contextual Bottom Sheet in Portrait)
	if portrait:
		inspector_panel.anchor_left = 0.0
		inspector_panel.anchor_right = 1.0
		inspector_panel.anchor_top = 0.46
		inspector_panel.anchor_bottom = 1.0
		inspector_panel.offset_left = 8.0 + pad_l
		inspector_panel.offset_right = -(8.0 + pad_r)
		inspector_panel.offset_top = 0.0
		inspector_panel.offset_bottom = -(_last_dock_height + 6.0)
	else:
		var insp_w: float = clampf(vp.x * 0.26, 290.0, 330.0)
		inspector_panel.anchor_left = 1.0
		inspector_panel.anchor_right = 1.0
		inspector_panel.anchor_top = 0.0
		inspector_panel.anchor_bottom = 1.0
		inspector_panel.offset_left = -(12.0 + pad_r + insp_w)
		inspector_panel.offset_right = -(12.0 + pad_r)
		inspector_panel.offset_top = _last_top_bar_bottom + 10.0
		inspector_panel.offset_bottom = -(_last_dock_height + 8.0)

	# 5. Placement Banner
	var pl_w: float = (vp.x - (16.0 + pad_l + pad_r)) if portrait else minf(600.0, vp.x - 24.0)
	var pl_h: float = 96.0 if (portrait or touch_ui) else 76.0
	_placement_banner.anchor_left = 0.5
	_placement_banner.anchor_right = 0.5
	_placement_banner.anchor_top = 0.0
	_placement_banner.offset_left = -pl_w * 0.5
	_placement_banner.offset_right = pl_w * 0.5
	_placement_banner.offset_top = _last_top_bar_bottom + 6.0
	_placement_banner.offset_bottom = _placement_banner.offset_top + pl_h
	_placement_cancel_btn.text = "Cancel" if touch_ui else "Cancel [Esc]"
	var pl_btn_h: float = 44.0 if touch_ui else 32.0
	_placement_confirm_btn.custom_minimum_size = Vector2(130.0, pl_btn_h)
	_placement_cancel_btn.custom_minimum_size = Vector2(96.0, pl_btn_h)

	# 6. Toast Stack & Celebration Banner
	var toast_w: float = minf(360.0, vp.x - (24.0 + pad_l + pad_r))
	toast_manager.anchor_left = 0.5
	toast_manager.anchor_right = 0.5
	toast_manager.anchor_top = 0.0
	toast_manager.offset_left = -toast_w * 0.5
	toast_manager.offset_right = toast_w * 0.5
	_update_toast_top_offset()

	var celeb_w: float = minf(450.0, vp.x - (24.0 + pad_l + pad_r))
	_celebration_banner.offset_left = -celeb_w * 0.5
	_celebration_banner.offset_right = celeb_w * 0.5

	# 7. Onboarding Card
	var onb_w: float = minf(304.0, vp.x - (16.0 + pad_l + pad_r))
	_onboarding_card.offset_left = (8.0 if portrait else 14.0) + pad_l
	_onboarding_card.offset_right = _onboarding_card.offset_left + onb_w
	_onboarding_card.offset_bottom = -(_last_dock_height + 8.0)
	_onboarding_card.offset_top = _onboarding_card.offset_bottom - 122.0

	# 8. Touch Camera Controls (bottom-right above dock, or top-right below top bar in Portrait if bottom is busy)
	_touch_cam_bar.anchor_left = 1.0
	_touch_cam_bar.anchor_right = 1.0
	if portrait:
		_touch_cam_bar.anchor_top = 0.0
		_touch_cam_bar.anchor_bottom = 0.0
		_touch_cam_bar.offset_right = -(8.0 + pad_r)
		_touch_cam_bar.offset_left = _touch_cam_bar.offset_right - 180.0
		_touch_cam_bar.offset_top = _last_top_bar_bottom + 8.0
		_touch_cam_bar.offset_bottom = _touch_cam_bar.offset_top + 56.0
	else:
		_touch_cam_bar.anchor_top = 1.0
		_touch_cam_bar.anchor_bottom = 1.0
		_touch_cam_bar.offset_right = -(12.0 + pad_r)
		_touch_cam_bar.offset_left = _touch_cam_bar.offset_right - 180.0
		_touch_cam_bar.offset_bottom = -(_last_dock_height + 10.0)
		_touch_cam_bar.offset_top = _touch_cam_bar.offset_bottom - 56.0

	_update_touch_cam_visibility()
	_refresh_onboarding()


func _update_toast_top_offset() -> void:
	if toast_manager == null:
		return
	if _placement_banner != null and _placement_banner.visible:
		toast_manager.offset_top = _placement_banner.offset_bottom + 8.0
	else:
		toast_manager.offset_top = _last_top_bar_bottom + 8.0


func _update_touch_cam_visibility() -> void:
	if _touch_cam_bar == null:
		return
	var touch_ui: bool = PlatformManager != null and PlatformManager.is_touch_ui_mode()
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	if not touch_ui:
		_touch_cam_bar.visible = false
		return
	# Hide when full-screen portrait drawer or placement banner occupies top area
	if portrait and (management_panels.visible or _placement_banner.visible):
		_touch_cam_bar.visible = false
	elif not portrait and inspector_panel.visible:
		_touch_cam_bar.visible = false
	else:
		_touch_cam_bar.visible = true


func _open_dock_tab(tab_id: String) -> void:
	AudioManager.play("click")
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	management_panels.open_tab(tab_id)
	if portrait and management_panels.visible and inspector_panel.visible:
		# Prevent Inspector bottom sheet and Portrait Management Sheet from overlapping
		inspector_panel.visible = false
	_update_dock_highlights()
	_refresh_onboarding()
	_update_touch_cam_visibility()


func _update_dock_highlights() -> void:
	var unclaimed: int = 0
	for oid in GameState.completed_objectives:
		if not GameState.claimed_objectives.has(oid):
			unclaimed += 1

	for tid in _dock_buttons:
		var info: Dictionary = _dock_buttons[tid]
		var btn: Button = info["btn"]
		var is_open: bool = (management_panels.visible and management_panels.active_tab == tid)
		UITheme.style_button(btn, info["col"], is_open, 12)
		if tid == "objectives" and unclaimed > 0:
			btn.text = "Objectives (%d)" % unclaimed
		elif tid == "research" and not GameState.active_research.is_empty():
			var ar: Dictionary = GameState.active_research
			var pct: int = clampi(int(round((float(ar.get("hours_done", 0.0)) / maxf(1.0, float(ar.get("hours_required", 12.0)))) * 100.0)), 0, 99)
			btn.text = "Research %d%%" % pct
		else:
			btn.text = str(info["base_label"])


func _connect_signals() -> void:
	if PlatformManager != null:
		PlatformManager.orientation_changed.connect(func(_p: bool, _sz: Vector2): _apply_responsive_layout())
		PlatformManager.platform_profile_changed.connect(_apply_responsive_layout)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.cash_changed.connect(func(_c: float, _d: float): _refresh_hud())
	GameState.time_updated.connect(_on_time_updated)
	GameState.speed_changed.connect(func(_s: int): _refresh_speed_buttons())
	GameState.economy_updated.connect(func(_s: Dictionary): _refresh_hud())
	GameState.employees_changed.connect(func():
		_refresh_hud()
		_refresh_onboarding()
	)
	GameState.research_points_changed.connect(func(_r: float): _refresh_hud())
	GameState.stage_changed.connect(func(s: int, info: Dictionary):
		_refresh_hud()
		_show_celebration("STAGE %d REACHED" % s, str(info.get("title", "")), str(info.get("unlock_summary", "")))
	)
	GameState.achievement_unlocked.connect(func(ach: Dictionary):
		_show_celebration("ACHIEVEMENT UNLOCKED", str(ach.get("title", "")), str(ach.get("desc", "")))
	)
	GameState.placement_mode_changed.connect(_on_placement_changed)
	GameState.building_constructed.connect(func(_p: String, _b: Dictionary): _refresh_onboarding())
	GameState.building_upgraded.connect(func(_p: String, _l: int): _refresh_onboarding())
	GameState.plot_purchased.connect(func(_p: String): _refresh_onboarding())
	GameState.objective_updated.connect(_update_dock_highlights)
	GameState.research_progress_changed.connect(func(_ar: Dictionary): _update_dock_highlights())
	GameState.research_unlocked.connect(func(_r: String): _update_dock_highlights())
	GameState.market_event_changed.connect(func(_e: Dictionary): _refresh_event_pill())
	GameState.game_loaded.connect(func():
		_refresh_hud()
		_refresh_onboarding()
	)
	GameState.game_reset.connect(func():
		_refresh_hud()
		_refresh_onboarding()
	)


func _on_selection_changed(plot_id: String) -> void:
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	if portrait and not plot_id.is_empty() and management_panels.visible:
		management_panels.close_panel()
	_refresh_onboarding()
	_update_touch_cam_visibility()


func _on_time_updated(d: int, h: float) -> void:
	var phase: String = "Day" if (h >= 6.0 and h < 18.0) else ("Dusk" if (h >= 18.0 and h < 21.0) else "Night")
	if _clock_lbl != null:
		_clock_lbl.text = "Day %d  •  %s (%s)" % [d, FormatUtils.format_hour(h), phase]
	if _p_clock_lbl != null:
		_p_clock_lbl.text = "D%d • %s" % [d, FormatUtils.format_hour(h)]


func _show_celebration(kicker: String, title: String, desc: String) -> void:
	if _celebration_banner == null:
		return
	if AudioManager != null and not AudioManager.vfx_enabled:
		return
	if _celebration_tween != null and _celebration_tween.is_valid():
		_celebration_tween.kill()
	_celebration_kicker.text = kicker
	_celebration_title.text = title
	_celebration_desc.text = desc
	_celebration_banner.visible = true
	_celebration_banner.modulate.a = 0.0
	var base_top: float = _last_top_bar_bottom + 10.0
	_celebration_banner.offset_top = base_top - 16.0
	_celebration_banner.offset_bottom = base_top + 62.0
	_celebration_tween = create_tween()
	_celebration_tween.set_parallel(true)
	_celebration_tween.tween_property(_celebration_banner, "modulate:a", 1.0, 0.28)
	_celebration_tween.tween_property(_celebration_banner, "offset_top", base_top, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_celebration_tween.tween_property(_celebration_banner, "offset_bottom", base_top + 78.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_celebration_tween.chain().tween_interval(3.6)
	_celebration_tween.tween_property(_celebration_banner, "modulate:a", 0.0, 0.45)
	_celebration_tween.tween_callback(func(): _celebration_banner.visible = false)


func _on_placement_changed(business_id: String) -> void:
	_has_valid_preview = false
	if business_id.is_empty():
		_placement_banner.visible = false
		_placement_confirm_btn.visible = false
		_placement_confirm_btn.disabled = true
		_update_toast_top_offset()
		_update_touch_cam_visibility()
		return
	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		_placement_banner.visible = false
		_update_toast_top_offset()
		_update_touch_cam_visibility()
		return
	var cost: float = GameState.get_effective_construction_cost(def)
	var touch_ui: bool = PlatformManager != null and PlatformManager.is_touch_ui_mode()
	if touch_ui:
		_placement_lbl.text = "Place %s (%s) — Tap a green plot to preview" % [def.display_name, FormatUtils.money(cost)]
		_placement_confirm_btn.text = "Tap a Plot First"
		_placement_confirm_btn.visible = true
		_placement_confirm_btn.disabled = true
	else:
		_placement_lbl.text = "Placing: %s (%s) — Left-click a green plot to construct" % [def.display_name, FormatUtils.money(cost)]
		_placement_confirm_btn.visible = false
		_placement_confirm_btn.disabled = true
	_placement_banner.visible = true
	_update_toast_top_offset()
	_update_touch_cam_visibility()


func on_placement_preview_changed(plot_id: String, business_id: String, check: Dictionary) -> void:
	if business_id.is_empty():
		return
	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		return
	var cost: float = GameState.get_effective_construction_cost(def)
	if plot_id.is_empty():
		_has_valid_preview = false
		_placement_confirm_btn.disabled = true
		_placement_confirm_btn.text = "Tap a Plot First"
		return
	var ok: bool = bool(check.get("ok", false))
	_has_valid_preview = ok
	_placement_confirm_btn.visible = true
	_placement_confirm_btn.disabled = not ok
	if ok:
		var dname: String = ""
		if GameState.plots.has(plot_id):
			var did: String = str(GameState.plots[plot_id].get("district_id", ""))
			dname = str(BusinessCatalog.get_district(did).get("name", ""))
		_placement_lbl.text = "Ready: %s on %s (%s)" % [def.display_name, dname, FormatUtils.money(cost)]
		_placement_lbl.add_theme_color_override("font_color", UITheme.EMERALD)
		_placement_confirm_btn.text = "Confirm Build (%s)" % FormatUtils.money(cost)
		UITheme.style_button(_placement_confirm_btn, UITheme.EMERALD, true, 12)
	else:
		var reason: String = str(check.get("reason", "Invalid plot"))
		_placement_lbl.text = "Cannot place %s here: %s" % [def.display_name, reason]
		_placement_lbl.add_theme_color_override("font_color", UITheme.AMBER)
		_placement_confirm_btn.text = "Invalid Plot"
		UITheme.style_button(_placement_confirm_btn, UITheme.AMBER, false, 12)


func _refresh_event_pill() -> void:
	var ev: Dictionary = GameState.active_event
	if ev.is_empty():
		if _event_btn != null:
			_event_btn.visible = false
		if _p_event_btn != null:
			_p_event_btn.visible = false
		return
	var is_warn: bool = (str(ev.get("kind", "")) == "warning")
	var col: Color = UITheme.AMBER if is_warn else UITheme.PURPLE
	if _event_btn != null:
		_event_btn.text = "EVENT: %s (%dd)" % [str(ev.get("title", "")), int(ev.get("remaining_days", 1))]
		_event_btn.tooltip_text = str(ev.get("desc", ""))
		UITheme.style_button(_event_btn, col, true, 11)
		_event_btn.visible = true
	if _p_event_btn != null:
		_p_event_btn.text = "Event (%dd)" % int(ev.get("remaining_days", 1))
		UITheme.style_button(_p_event_btn, col, true, 10)
		_p_event_btn.visible = true


func _refresh_hud() -> void:
	var snap: Dictionary = GameState.last_economy_snapshot
	var cash_str: String = FormatUtils.money(GameState.cash)
	var cash_col: Color = UITheme.GOLD if GameState.cash >= 0.0 else UITheme.ROSE
	_cash_lbl.text = cash_str
	_cash_lbl.add_theme_color_override("font_color", cash_col)
	if _p_cash_lbl != null:
		_p_cash_lbl.text = cash_str
		_p_cash_lbl.add_theme_color_override("font_color", cash_col)

	var rev: float = float(snap.get("revenue", 0.0))
	var daily_exp: float = float(snap.get("expenses", 0.0))
	var net: float = float(snap.get("net_profit", 0.0))
	var net_str: String = FormatUtils.money_signed(net)
	var net_col: Color = UITheme.EMERALD if net >= 0.0 else UITheme.ROSE
	_rev_lbl.text = "+" + FormatUtils.money(rev)
	_exp_lbl.text = "-" + FormatUtils.money(daily_exp)
	_net_lbl.text = net_str
	_net_lbl.add_theme_color_override("font_color", net_col)
	if _p_net_lbl != null:
		_p_net_lbl.text = net_str
		_p_net_lbl.add_theme_color_override("font_color", net_col)

	var wf_txt: String = "%d / %d" % [GameState.employees.size(), GameState.get_workforce_capacity()]
	var pop_txt: String = FormatUtils.compact_int(GameState.get_city_population())
	var rp_txt: String = "%d RP" % int(floor(GameState.research_points))
	_staff_lbl.text = wf_txt
	_pop_lbl.text = pop_txt
	_rp_lbl.text = rp_txt
	if _p_staff_lbl != null:
		_p_staff_lbl.text = "Stf %d/%d" % [GameState.employees.size(), GameState.get_workforce_capacity()]
	if _p_pop_lbl != null:
		_p_pop_lbl.text = "Pop " + pop_txt
	if _p_rp_lbl != null:
		_p_rp_lbl.text = rp_txt

	var sinfo: Dictionary = BusinessCatalog.get_stage_info(GameState.current_stage)
	var scol: Color = sinfo["color"]
	_stage_lbl.text = "Stage %d: %s" % [GameState.current_stage, sinfo["title"]]
	_stage_lbl.add_theme_color_override("font_color", scol)
	if _p_stage_lbl != null:
		_p_stage_lbl.text = "S%d" % GameState.current_stage
		_p_stage_lbl.add_theme_color_override("font_color", scol)
		UITheme.style_panel(_p_stage_badge, Color(0.05, 0.12, 0.20, 0.96), scol, 6, 7, 4)

	_on_time_updated(GameState.day, GameState.hour)
	_refresh_speed_buttons()
	_update_dock_highlights()
	_refresh_event_pill()


func _refresh_speed_buttons() -> void:
	for s in _speed_buttons:
		var btn: Button = _speed_buttons[s]
		var active: bool = (GameState.sim_speed == s)
		var col: Color = UITheme.AMBER if s == 0 else UITheme.CYAN
		UITheme.style_button(btn, col, active, 11)
	if _p_speed_btn != null:
		var labels: Array[String] = ["||", "1x", "2x", "4x"]
		var idx: int = clampi(GameState.sim_speed, 0, 3)
		_p_speed_btn.text = labels[idx]
		UITheme.style_button(_p_speed_btn, UITheme.AMBER if idx == 0 else UITheme.CYAN, true, 13)


func _refresh_onboarding() -> void:
	if _onboarding_card == null:
		return
	var portrait: bool = PlatformManager != null and PlatformManager.is_portrait()
	if GameState.onboarding_dismissed or management_panels.visible or (portrait and inspector_panel.visible):
		_onboarding_card.visible = false
		return

	var step1: bool = GameState.buildings.size() >= 1
	var step2: bool = GameState.employees.size() >= 2
	var step3: bool = GameState.total_upgrades_performed >= 1
	var step4: bool = GameState.buildings.size() >= 2
	if step1 and step2 and step3 and step4:
		_onboarding_card.visible = false
		return

	_onboarding_card.visible = true
	for c in _onboarding_list.get_children():
		c.queue_free()
	var touch_ui: bool = PlatformManager != null and PlatformManager.is_touch_ui_mode()
	var steps: Array[Dictionary] = [
		{"done": step1, "txt": "1. Build your first shop on the green plot"},
		{"done": step2, "txt": "2. Hire 2 workers (%s +Quick Hire)" % ("tap" if touch_ui else "click")},
		{"done": step3, "txt": "3. Upgrade a building to Level 2"},
		{"done": step4, "txt": "4. Buy an adjacent plot & expand"},
	]
	for st in steps:
		var done: bool = bool(st["done"])
		var prefix: String = "[DONE] " if done else "[  ] "
		var l := UITheme.make_label(prefix + str(st["txt"]), 11, UITheme.EMERALD if done else UITheme.TEXT_MAIN)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_onboarding_list.add_child(l)


func handle_back_action() -> bool:
	if not GameState.placement_business_id.is_empty():
		placement_cancel_requested.emit()
		GameState.set_placement_mode("")
		AudioManager.play("click")
		return true
	if management_panels != null and management_panels.visible:
		management_panels.close_panel()
		_update_dock_highlights()
		_refresh_onboarding()
		return true
	if not GameState.selected_plot_id.is_empty():
		GameState.select_plot("")
		AudioManager.play("click")
		return true
	# Nothing open: open Settings tab cleanly instead of abrupt exit on Android
	_open_dock_tab("settings")
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sim_toggle_pause"):
		AudioManager.play("click")
		GameState.toggle_pause()
	elif event.is_action_pressed("sim_speed_1"):
		AudioManager.play("click")
		GameState.set_sim_speed(1)
	elif event.is_action_pressed("sim_speed_2"):
		AudioManager.play("click")
		GameState.set_sim_speed(2)
	elif event.is_action_pressed("sim_speed_3"):
		AudioManager.play("click")
		GameState.set_sim_speed(3)
	elif event.is_action_pressed("cancel_action") and management_panels.visible:
		management_panels.close_panel()
		_update_dock_highlights()
		_refresh_onboarding()
		get_viewport().set_input_as_handled()
