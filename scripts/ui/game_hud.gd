class_name GameHUD
extends CanvasLayer

## Main commercial management HUD for NEON NEXUS: BILLIONAIRE CITY.
## Hosts Top Status Bar, 9-Interface Bottom Dock, Inspector, Management Drawer,
## Placement Mode Banner, Onboarding Quick-Start Card, and Toast Stack.

signal focus_world_requested(world_pos: Vector3)
signal return_to_menu_requested()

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

var _speed_buttons: Dictionary = {}
var _dock_buttons: Dictionary = {}
var _placement_banner: PanelContainer
var _placement_lbl: Label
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


func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_signals()
	_refresh_hud()
	_refresh_onboarding()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# === 1. TOP HUD BAR ===
	var top_bar := PanelContainer.new()
	top_bar.name = "TopBar"
	top_bar.anchor_left = 0.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 12.0
	top_bar.offset_top = 10.0
	top_bar.offset_right = -12.0
	top_bar.offset_bottom = 66.0
	UITheme.style_panel(top_bar, UITheme.BG_DEEP, UITheme.BORDER_GLOW, 10, 14, 6)
	root.add_child(top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_hb)

	# Brand + Stage Pill
	var brand_vb := VBoxContainer.new()
	brand_vb.add_theme_constant_override("separation", 0)
	brand_vb.add_child(UITheme.make_label("NEON NEXUS", 15, UITheme.CYAN))
	_stage_lbl = UITheme.make_label("Stage 1: Startup Entrepreneur", 10, UITheme.TEXT_DIM)
	brand_vb.add_child(_stage_lbl)
	top_hb.add_child(brand_vb)

	# Cash & Financial Counters
	_cash_lbl = _add_stat_pill(top_hb, "CASH", "$18,000", UITheme.GOLD, 16)
	_rev_lbl = _add_stat_pill(top_hb, "INCOME/D", "$0", UITheme.CYAN, 13)
	_exp_lbl = _add_stat_pill(top_hb, "EXPENSE/D", "$0", UITheme.ROSE, 13)
	_net_lbl = _add_stat_pill(top_hb, "NET PROFIT/D", "$0", UITheme.EMERALD, 14)
	_staff_lbl = _add_stat_pill(top_hb, "WORKFORCE", "0/12", UITheme.TEXT_MAIN, 13)
	_pop_lbl = _add_stat_pill(top_hb, "POPULATION", "450", UITheme.EMERALD, 13)
	_rp_lbl = _add_stat_pill(top_hb, "RESEARCH", "25 RP", UITheme.PURPLE, 13)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(spacer)

	# Active Market Event Pill (visible only during active events; clicks open Overview)
	_event_btn = Button.new()
	_event_btn.name = "EventPill"
	_event_btn.visible = false
	_event_btn.custom_minimum_size = Vector2(0, 28)
	UITheme.style_button(_event_btn, UITheme.PURPLE, true, 11)
	_event_btn.pressed.connect(func(): _open_dock_tab("overview"))
	top_hb.add_child(_event_btn)

	# Clock + Simulation Speed Controls
	var clock_vb := VBoxContainer.new()
	clock_vb.add_theme_constant_override("separation", 0)
	clock_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_clock_lbl = UITheme.make_label("Day 1  •  08:00", 13, UITheme.TEXT_MAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	clock_vb.add_child(_clock_lbl)
	top_hb.add_child(clock_vb)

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
	top_hb.add_child(spd_hb)

	var quick_save := Button.new()
	quick_save.text = "Save"
	quick_save.custom_minimum_size = Vector2(56, 30)
	UITheme.style_button(quick_save, UITheme.EMERALD, false, 12)
	quick_save.pressed.connect(func(): SaveManager.save_game())
	top_hb.add_child(quick_save)

	# === 2. PLACEMENT MODE BANNER (Top-Center) ===
	_placement_banner = PanelContainer.new()
	_placement_banner.name = "PlacementBanner"
	_placement_banner.anchor_left = 0.5
	_placement_banner.anchor_right = 0.5
	_placement_banner.anchor_top = 0.0
	_placement_banner.offset_left = -270.0
	_placement_banner.offset_right = 270.0
	_placement_banner.offset_top = 74.0
	_placement_banner.offset_bottom = 114.0
	_placement_banner.visible = false
	UITheme.style_panel(_placement_banner, Color(0.05, 0.16, 0.22, 0.96), UITheme.EMERALD, 8, 14, 6)
	var pl_hb := HBoxContainer.new()
	pl_hb.add_theme_constant_override("separation", 10)
	_placement_banner.add_child(pl_hb)
	_placement_lbl = UITheme.make_label("Placing Business...", 13, UITheme.EMERALD)
	_placement_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl_hb.add_child(_placement_lbl)
	var cancel_pl := Button.new()
	cancel_pl.text = "Cancel [Esc]"
	UITheme.style_button(cancel_pl, UITheme.ROSE, false, 11)
	cancel_pl.pressed.connect(func():
		AudioManager.play("click")
		GameState.set_placement_mode("")
	)
	pl_hb.add_child(cancel_pl)
	root.add_child(_placement_banner)

	# === 3. MANAGEMENT DRAWER (Left Side) ===
	management_panels = ManagementPanels.new()
	management_panels.name = "ManagementPanels"
	management_panels.anchor_left = 0.0
	management_panels.anchor_top = 0.0
	management_panels.anchor_bottom = 1.0
	management_panels.offset_left = 12.0
	management_panels.offset_top = 76.0
	management_panels.offset_right = 572.0
	management_panels.offset_bottom = -74.0
	management_panels.focus_world_requested.connect(func(p: Vector3): focus_world_requested.emit(p))
	management_panels.return_to_menu_requested.connect(func(): return_to_menu_requested.emit())
	management_panels.panel_closed.connect(func():
		_update_dock_highlights()
		_refresh_onboarding()
	)
	root.add_child(management_panels)

	# === 4. BUILDING / PLOT INSPECTOR (Right Side) ===
	inspector_panel = InspectorPanel.new()
	inspector_panel.name = "InspectorPanel"
	inspector_panel.anchor_left = 1.0
	inspector_panel.anchor_right = 1.0
	inspector_panel.anchor_top = 0.0
	inspector_panel.anchor_bottom = 1.0
	inspector_panel.offset_left = -342.0
	inspector_panel.offset_right = -12.0
	inspector_panel.offset_top = 76.0
	inspector_panel.offset_bottom = -74.0
	inspector_panel.open_construction_requested.connect(func(): _open_dock_tab("construction"))
	root.add_child(inspector_panel)

	# === 5. TOAST NOTIFICATIONS (Top-Center — never overlaps Inspector or Left Drawer!) ===
	toast_manager = ToastManager.new()
	toast_manager.name = "ToastManager"
	toast_manager.anchor_left = 0.5
	toast_manager.anchor_right = 0.5
	toast_manager.anchor_top = 0.0
	toast_manager.offset_left = -180.0
	toast_manager.offset_right = 180.0
	toast_manager.offset_top = 74.0
	root.add_child(toast_manager)

	# === 6. ONBOARDING QUICK-START CARD (Bottom-Left) ===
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
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(clbl)
	root.add_child(_celebration_banner)

	# === 7. BOTTOM NAVIGATION DOCK (All 9 Interfaces) ===
	var dock := PanelContainer.new()
	dock.name = "BottomDock"
	dock.anchor_left = 0.5
	dock.anchor_right = 0.5
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = -465.0
	dock.offset_right = 465.0
	dock.offset_top = -62.0
	dock.offset_bottom = -10.0
	UITheme.style_panel(dock, UITheme.BG_DEEP, UITheme.BORDER_GLOW, 12, 10, 6)
	root.add_child(dock)

	var dhb := HBoxContainer.new()
	dhb.alignment = BoxContainer.ALIGNMENT_CENTER
	dhb.add_theme_constant_override("separation", 6)
	dock.add_child(dhb)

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
		dhb.add_child(btn)


func _add_stat_pill(parent: Node, title: String, initial_val: String, val_col: Color, val_sz: int) -> Label:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(UITheme.make_label(title, 9, UITheme.TEXT_DIM))
	var vl := UITheme.make_label(initial_val, val_sz, val_col)
	vb.add_child(vl)
	parent.add_child(vb)
	return vl


func _open_dock_tab(tab_id: String) -> void:
	AudioManager.play("click")
	management_panels.open_tab(tab_id)
	_update_dock_highlights()
	_refresh_onboarding()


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


func _on_time_updated(d: int, h: float) -> void:
	if _clock_lbl != null:
		var phase: String = "Day" if (h >= 6.0 and h < 18.0) else ("Dusk" if (h >= 18.0 and h < 21.0) else "Night")
		_clock_lbl.text = "Day %d  •  %s (%s)" % [d, FormatUtils.format_hour(h), phase]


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
	_celebration_banner.offset_top = 56.0
	_celebration_banner.offset_bottom = 130.0
	_celebration_tween = create_tween()
	_celebration_tween.set_parallel(true)
	_celebration_tween.tween_property(_celebration_banner, "modulate:a", 1.0, 0.28)
	_celebration_tween.tween_property(_celebration_banner, "offset_top", 78.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_celebration_tween.tween_property(_celebration_banner, "offset_bottom", 152.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_celebration_tween.chain().tween_interval(3.6)
	_celebration_tween.tween_property(_celebration_banner, "modulate:a", 0.0, 0.45)
	_celebration_tween.tween_callback(func(): _celebration_banner.visible = false)


func _on_placement_changed(business_id: String) -> void:
	if business_id.is_empty():
		_placement_banner.visible = false
		if toast_manager != null:
			toast_manager.offset_top = 74.0
		return
	var def: BusinessDefinition = BusinessCatalog.get_definition(business_id)
	if def == null:
		_placement_banner.visible = false
		if toast_manager != null:
			toast_manager.offset_top = 74.0
		return
	var cost: float = GameState.get_effective_construction_cost(def)
	_placement_lbl.text = "Placing: %s (%s) — Left-click a green plot to construct" % [def.display_name, FormatUtils.money(cost)]
	_placement_banner.visible = true
	if toast_manager != null:
		toast_manager.offset_top = 122.0


func _refresh_event_pill() -> void:
	if _event_btn == null:
		return
	var ev: Dictionary = GameState.active_event
	if ev.is_empty():
		_event_btn.visible = false
		return
	_event_btn.text = "EVENT: %s (%dd)" % [str(ev.get("title", "")), int(ev.get("remaining_days", 1))]
	_event_btn.tooltip_text = str(ev.get("desc", ""))
	var is_warn: bool = (str(ev.get("kind", "")) == "warning")
	UITheme.style_button(_event_btn, UITheme.AMBER if is_warn else UITheme.PURPLE, true, 11)
	_event_btn.visible = true


func _refresh_hud() -> void:
	var snap: Dictionary = GameState.last_economy_snapshot
	_cash_lbl.text = FormatUtils.money(GameState.cash)
	_cash_lbl.add_theme_color_override("font_color", UITheme.GOLD if GameState.cash >= 0.0 else UITheme.ROSE)
	var rev: float = float(snap.get("revenue", 0.0))
	var daily_exp: float = float(snap.get("expenses", 0.0))
	var net: float = float(snap.get("net_profit", 0.0))
	_rev_lbl.text = "+" + FormatUtils.money(rev)
	_exp_lbl.text = "-" + FormatUtils.money(daily_exp)
	_net_lbl.text = FormatUtils.money_signed(net)
	_net_lbl.add_theme_color_override("font_color", UITheme.EMERALD if net >= 0.0 else UITheme.ROSE)
	_staff_lbl.text = "%d / %d" % [GameState.employees.size(), GameState.get_workforce_capacity()]
	_pop_lbl.text = FormatUtils.compact_int(GameState.get_city_population())
	_rp_lbl.text = "%d RP" % int(floor(GameState.research_points))

	var sinfo: Dictionary = BusinessCatalog.get_stage_info(GameState.current_stage)
	_stage_lbl.text = "Stage %d: %s" % [GameState.current_stage, sinfo["title"]]
	_stage_lbl.add_theme_color_override("font_color", sinfo["color"])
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


func _refresh_onboarding() -> void:
	if _onboarding_card == null:
		return
	if GameState.onboarding_dismissed or management_panels.visible:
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
	var steps: Array[Dictionary] = [
		{"done": step1, "txt": "1. Build your first shop on the green plot"},
		{"done": step2, "txt": "2. Hire 2 workers (click +Quick Hire)"},
		{"done": step3, "txt": "3. Upgrade a building to Level 2"},
		{"done": step4, "txt": "4. Buy an adjacent plot & expand"},
	]
	for st in steps:
		var done: bool = bool(st["done"])
		var prefix: String = "[DONE] " if done else "[  ] "
		var l := UITheme.make_label(prefix + str(st["txt"]), 11, UITheme.EMERALD if done else UITheme.TEXT_MAIN)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_onboarding_list.add_child(l)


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
