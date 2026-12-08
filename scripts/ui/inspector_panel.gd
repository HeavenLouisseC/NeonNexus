class_name InspectorPanel
extends PanelContainer

## Right-side contextual inspector for selected plots and constructed businesses.
## Shows real financials, staffing, upgrades, land purchase, and quick build shortcuts.

signal open_construction_requested()

var _scroll: ScrollContainer
var _content: VBoxContainer
var _demolish_confirm_plot: String = ""
var _dirty: bool = false
var _dirty_timer: float = 0.0
var _is_portrait_mode: bool = false
var _is_touch_mode: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(0, 0)
	clip_contents = true
	UITheme.style_panel(self, UITheme.BG_PANEL, UITheme.BORDER_GLOW, 10, 14, 12)
	visible = false

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	_scroll.add_child(_content)

	if PlatformManager != null:
		_is_portrait_mode = PlatformManager.is_portrait()
		_is_touch_mode = PlatformManager.is_touch_ui_mode()
		PlatformManager.orientation_changed.connect(func(p: bool, _sz: Vector2): set_responsive_mode(p, PlatformManager.is_touch_ui_mode()))
		PlatformManager.platform_profile_changed.connect(func(): set_responsive_mode(PlatformManager.is_portrait(), PlatformManager.is_touch_ui_mode()))

	GameState.selection_changed.connect(_on_selection_changed)
	GameState.economy_updated.connect(func(_snap: Dictionary): _dirty = true)
	GameState.building_constructed.connect(func(_p: String, _b: Dictionary): _refresh_if_visible())
	GameState.building_upgraded.connect(func(_p: String, _l: int): _refresh_if_visible())
	GameState.building_demolished.connect(func(_p: String): _refresh_if_visible())
	GameState.building_operations_changed.connect(func(_p: String): _refresh_if_visible())
	GameState.plot_purchased.connect(func(_p: String): _refresh_if_visible())
	GameState.district_unlocked.connect(func(_d: String): _refresh_if_visible())
	GameState.employees_changed.connect(_refresh_if_visible)
	GameState.cash_changed.connect(func(_c: float, _d: float): _dirty = true)
	GameState.game_loaded.connect(_refresh_if_visible)
	GameState.game_reset.connect(func(): visible = false)


func _process(delta: float) -> void:
	if not visible or not _dirty:
		return
	if Input.get_mouse_button_mask() != 0:
		return
	_dirty_timer += delta
	if _dirty_timer >= 1.4:
		_dirty_timer = 0.0
		_dirty = false
		_refresh_if_visible()


func _on_selection_changed(plot_id: String) -> void:
	_demolish_confirm_plot = ""
	_dirty = false
	_dirty_timer = 0.0
	if plot_id.is_empty() or not GameState.plots.has(plot_id):
		visible = false
		return
	visible = true
	_rebuild(plot_id, false)


func _refresh_if_visible() -> void:
	if not visible:
		return
	var pid: String = GameState.selected_plot_id
	if pid.is_empty() or not GameState.plots.has(pid):
		visible = false
		return
	_rebuild(pid, true)


func _clear() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()


func set_responsive_mode(portrait: bool, touch_ui: bool) -> void:
	var changed: bool = (_is_portrait_mode != portrait or _is_touch_mode != touch_ui)
	_is_portrait_mode = portrait
	_is_touch_mode = touch_ui
	custom_minimum_size = Vector2(0, 0) if portrait else Vector2(280, 0)
	if changed and visible:
		_refresh_if_visible()


func _add_header(title: String, subtitle: String, accent: Color) -> void:
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.add_theme_constant_override("separation", 1)
	var t_lbl := UITheme.make_label(title, 16, accent)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var s_lbl := UITheme.make_label(subtitle, 11, UITheme.TEXT_DIM)
	s_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(t_lbl)
	tvb.add_child(s_lbl)
	hb.add_child(tvb)

	var close_btn := Button.new()
	close_btn.text = "Close" if _is_touch_mode else "X"
	close_btn.custom_minimum_size = Vector2(56, 44) if _is_touch_mode else Vector2(30, 28)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UITheme.style_button(close_btn, UITheme.ROSE, false, 12)
	close_btn.pressed.connect(func():
		AudioManager.play("click")
		GameState.select_plot("")
	)
	hb.add_child(close_btn)
	_content.add_child(hb)
	_content.add_child(UITheme.make_divider())


func _add_kv(parent: Node, key: String, val: String, val_col: Color = UITheme.TEXT_MAIN) -> void:
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 8)
	var kl := UITheme.make_label(key, 12, UITheme.TEXT_DIM)
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb.add_child(kl)
	var vl := UITheme.make_label(val, 12, val_col, HORIZONTAL_ALIGNMENT_RIGHT)
	vl.size_flags_horizontal = Control.SIZE_SHRINK_END
	hb.add_child(vl)
	parent.add_child(hb)


func _rebuild(plot_id: String, preserve_scroll: bool = false) -> void:
	var prev_y: int = _scroll.scroll_vertical if preserve_scroll else 0
	_clear()
	var p: Dictionary = GameState.plots[plot_id]
	var did: String = str(p["district_id"])
	var dinfo: Dictionary = BusinessCatalog.get_district(did)
	var dname: String = str(dinfo.get("name", did))
	var dcol: Color = dinfo.get("color", UITheme.CYAN)

	if GameState.buildings.has(plot_id):
		_build_business_inspector(plot_id, dname)
	elif not GameState.is_district_unlocked(did):
		_build_locked_district_inspector(did, dinfo)
	elif not bool(p["owned"]):
		_build_purchasable_plot_inspector(plot_id, p, dinfo, dcol)
	else:
		_build_empty_owned_inspector(plot_id, dinfo, dcol)
	if _is_touch_mode:
		UITheme.apply_touch_targets_recursive(_content, 44.0, true)
	if preserve_scroll:
		call_deferred("_restore_scroll", prev_y)
	else:
		_scroll.scroll_vertical = 0


func _restore_scroll(y: int) -> void:
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = y


func _build_locked_district_inspector(did: String, dinfo: Dictionary) -> void:
	var dcol: Color = dinfo.get("color", UITheme.CYAN)
	var check: Dictionary = GameState.can_unlock_district(did)
	var min_st: int = int(dinfo.get("min_stage", 1))
	_add_header(str(dinfo["name"]), "District Locked  •  Stage %d+" % min_st, dcol)
	var desc := UITheme.make_label(str(dinfo.get("description", "")), 12, UITheme.TEXT_MAIN)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(desc)

	var cost: float = float(dinfo.get("unlock_cost", 0.0))
	_add_kv(_content, "Unlock License", FormatUtils.money(cost), UITheme.GOLD)
	_add_kv(_content, "Required Stage", "Stage %d (%s)" % [min_st, str(BusinessCatalog.get_stage_info(min_st).get("title", ""))], UITheme.EMERALD if GameState.current_stage >= min_st else UITheme.AMBER)
	_add_kv(_content, "Commercial Parcels", "12 Buildable Plots", UITheme.CYAN)
	_add_kv(_content, "Specialization", "+%d%% %s" % [int(float(dinfo.get("bonus_pct", 0.0)) * 100.0), str(dinfo.get("bonus_category", ""))], dcol)

	var btn := Button.new()
	btn.text = "Unlock %s (%s)" % [str(dinfo["name"]), FormatUtils.money(cost)]
	btn.disabled = not bool(check["ok"])
	if not bool(check["ok"]):
		btn.tooltip_text = str(check["reason"])
	UITheme.style_button(btn, dcol, true, 13)
	btn.pressed.connect(func(): GameState.unlock_district(did))
	_content.add_child(btn)
	if not bool(check["ok"]):
		var rl := UITheme.make_label(str(check["reason"]), 11, UITheme.AMBER)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(rl)


func _build_purchasable_plot_inspector(plot_id: String, p: Dictionary, dinfo: Dictionary, dcol: Color) -> void:
	_add_header("Available Plot", str(dinfo.get("name", "")), dcol)
	var price: float = float(p["price"])
	var desc := UITheme.make_label("Acquire this commercial parcel to construct new businesses and expand your skyline.", 12, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(desc)

	var info_card := PanelContainer.new()
	UITheme.style_panel(info_card, UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 8, 10, 8)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 4)
	info_card.add_child(ivb)
	_add_kv(ivb, "Land Price", FormatUtils.money(price), UITheme.GOLD)
	_add_kv(ivb, "District Bonus", "+%d%% %s" % [int(float(dinfo.get("bonus_pct", 0.0)) * 100.0), str(dinfo.get("bonus_category", ""))], dcol)
	var perk := UITheme.make_label(str(dinfo.get("description", "")), 11, UITheme.TEXT_DIM)
	perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.add_child(perk)
	_content.add_child(info_card)

	var btn := Button.new()
	btn.text = "Purchase Plot (%s)" % FormatUtils.money(price)
	btn.disabled = not GameState.can_afford(price)
	UITheme.style_button(btn, UITheme.EMERALD, true, 13)
	btn.pressed.connect(func(): GameState.purchase_plot(plot_id))
	_content.add_child(btn)


func _build_empty_owned_inspector(plot_id: String, dinfo: Dictionary, dcol: Color) -> void:
	_add_header("Owned Plot — Ready!", str(dinfo.get("name", "")), UITheme.EMERALD)
	var desc := UITheme.make_label(str(dinfo.get("description", "")), 12, dcol)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(desc)

	var open_btn := Button.new()
	open_btn.text = "Browse All Businesses..."
	UITheme.style_button(open_btn, UITheme.CYAN, true, 13)
	open_btn.pressed.connect(func():
		AudioManager.play("click")
		open_construction_requested.emit()
	)
	_content.add_child(open_btn)
	_content.add_child(UITheme.make_divider())
	_content.add_child(UITheme.make_label("Quick Build on This Plot:", 12, UITheme.TEXT_DIM))

	# Show top 4 unlocked affordable businesses right in the inspector for snappy gameplay!
	var shown: int = 0
	for def in BusinessCatalog.get_all_definitions():
		if def.unlock_stage > GameState.current_stage:
			continue
		if not def.required_research.is_empty() and not GameState.has_research(def.required_research):
			continue
		var cost: float = GameState.get_effective_construction_cost(def)
		var qb := Button.new()
		qb.text = "%s  (%s)" % [def.display_name, FormatUtils.money(cost)]
		qb.disabled = not GameState.can_afford(cost)
		UITheme.style_button(qb, def.neon_color, false, 12)
		var bid: String = def.id
		qb.pressed.connect(func():
			GameState.construct_building(plot_id, bid)
		)
		_content.add_child(qb)
		shown += 1
		if shown >= 5:
			break


func _build_business_inspector(plot_id: String, district_name: String) -> void:
	var b: Dictionary = GameState.buildings[plot_id]
	var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
	if def == null:
		return
	var lv: int = int(b["level"])
	var fin: Dictionary = EconomyManager.calculate_building_financials(plot_id)

	var stars: String = "*".repeat(lv)
	_add_header(def.display_name, "%s  •  Lv.%d/%d %s  •  %s" % [def.category, lv, def.max_level, stars, district_name], def.neon_color)

	# Status & Health pills
	var status: String = str(fin.get("status", "Active"))
	var is_open: bool = bool(fin.get("is_open", true))
	var health_score: int = int(fin.get("health_score", 100))
	var health_grade: String = str(fin.get("health_grade", "Healthy"))
	var st_col: Color = UITheme.EMERALD
	if not is_open:
		st_col = UITheme.TEXT_DIM
	elif status.begins_with("Operating at Loss"):
		st_col = UITheme.ROSE
	elif status.begins_with("Understaffed") or status == "Supply Bottleneck":
		st_col = UITheme.AMBER
	elif status == "Booming":
		st_col = UITheme.CYAN

	var h_col: Color = UITheme.EMERALD if health_score >= 70 else (UITheme.AMBER if health_score >= 45 else UITheme.ROSE)
	if not is_open:
		h_col = UITheme.TEXT_DIM

	var badge_row := HFlowContainer.new()
	badge_row.add_theme_constant_override("h_separation", 6)
	badge_row.add_theme_constant_override("v_separation", 4)
	badge_row.add_child(UITheme.make_badge(status, st_col))
	badge_row.add_child(UITheme.make_badge("Health %d (%s)" % [health_score, health_grade], h_col))
	var dist_b: float = float(fin.get("district_bonus", 0.0))
	if dist_b > 0.01:
		badge_row.add_child(UITheme.make_badge("+%d%% District" % int(round(dist_b * 100.0)), UITheme.GOLD))
	_content.add_child(badge_row)

	# Plain-language Business Health Diagnosis Card
	var diag_issues: Array = fin.get("issues", [])
	var diag_card := PanelContainer.new()
	UITheme.style_panel(diag_card, UITheme.BG_CARD, h_col if not diag_issues.is_empty() else UITheme.BORDER_SUBTLE, 8, 10, 7)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	diag_card.add_child(dvb)
	if diag_issues.is_empty():
		var ok_l := UITheme.make_label("Diagnosis: " + str(fin.get("diagnosis", "Operating smoothly.")), 11, UITheme.EMERALD)
		ok_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dvb.add_child(ok_l)
	else:
		dvb.add_child(UITheme.make_label("OPERATIONAL DIAGNOSTICS", 10, h_col))
		for iss_idx in range(mini(3, diag_issues.size())):
			var il := UITheme.make_label("• " + str(diag_issues[iss_idx]), 11, UITheme.TEXT_MAIN)
			il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dvb.add_child(il)
	_content.add_child(diag_card)

	# Operational Controls: Open/Pause Toggle & Pricing Strategy (Budget / Standard / Premium)
	var ops_card := PanelContainer.new()
	UITheme.style_panel(ops_card, UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 8, 10, 8)
	var ovb := VBoxContainer.new()
	ovb.add_theme_constant_override("separation", 6)
	ops_card.add_child(ovb)

	var toggle_btn := Button.new()
	toggle_btn.text = "Pause Operations (Standby 35% Maint)" if is_open else "Resume Business Operations"
	UITheme.style_button(toggle_btn, UITheme.AMBER if is_open else UITheme.EMERALD, not is_open, 11)
	toggle_btn.pressed.connect(func(): GameState.set_building_open(plot_id, not is_open))
	ovb.add_child(toggle_btn)

	ovb.add_child(UITheme.make_label("PRICING STRATEGY", 10, UITheme.TEXT_DIM))
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 5)
	var cur_tier: int = int(fin.get("pricing_tier", 1))
	var tier_tips: Array[String] = [
		"Budget: +18% Demand, -12% Margin (best for low demand or saturated districts)",
		"Standard: Balanced Demand and Margin",
		"Premium: -14% Demand, +16% Margin (best when demand exceeds capacity)",
	]
	for ti in range(3):
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.text = EconomyConfig.PRICING_NAMES[ti]
		pbtn.tooltip_text = tier_tips[ti]
		pbtn.disabled = not is_open
		UITheme.style_button(pbtn, UITheme.CYAN, cur_tier == ti and is_open, 11)
		var cap_ti: int = ti
		pbtn.pressed.connect(func(): GameState.set_building_pricing(plot_id, cap_ti))
		price_row.add_child(pbtn)
	ovb.add_child(price_row)
	# Visible inline pricing hint (no hover tooltip required on touchscreen!)
	var active_tip := UITheme.make_label(tier_tips[clampi(cur_tier, 0, 2)], 10, UITheme.TEXT_DIM)
	active_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ovb.add_child(active_tip)
	_content.add_child(ops_card)

	# Financials card
	var fin_card := PanelContainer.new()
	UITheme.style_panel(fin_card, UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 8, 10, 8)
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 3)
	fin_card.add_child(fvb)
	var d_rev: float = float(fin.get("daily_revenue", 0.0))
	var d_exp: float = float(fin.get("daily_expenses", 0.0))
	var d_prof: float = float(fin.get("daily_profit", 0.0))
	_add_kv(fvb, "Daily Revenue", FormatUtils.money(d_rev), UITheme.CYAN)
	_add_kv(fvb, "Daily Expenses", "-" + FormatUtils.money(d_exp), UITheme.ROSE)
	_add_kv(fvb, "  • Wages / Maint / Stock", "%s / %s / %s" % [
		FormatUtils.money(float(fin.get("salaries", 0.0))),
		FormatUtils.money(float(fin.get("maintenance", 0.0))),
		FormatUtils.money(float(fin.get("resource_cost", 0.0))),
	], UITheme.TEXT_DIM)
	fvb.add_child(UITheme.make_divider())
	_add_kv(fvb, "Net Daily Profit", FormatUtils.money_signed(d_prof), UITheme.EMERALD if d_prof >= 0.0 else UITheme.ROSE)
	_add_kv(fvb, "Lifetime Earned", FormatUtils.money(float(b.get("total_earned", 0.0))), UITheme.GOLD)
	var rp_day: float = float(fin.get("rp_per_day", 0.0))
	if rp_day > 0.05:
		_add_kv(fvb, "Research Output", "+%.1f RP/day" % rp_day, UITheme.PURPLE)
	_content.add_child(fin_card)

	# Efficiency, Demand & Capacity gauges
	var eff: float = float(fin.get("overall_efficiency", 0.0))
	_add_kv(_content, "Overall Efficiency", FormatUtils.percent(eff), UITheme.EMERALD if eff >= 0.9 else UITheme.AMBER)
	var pb := ProgressBar.new()
	pb.max_value = 150.0
	pb.value = clampf(eff * 100.0, 0.0, 150.0)
	UITheme.style_progress(pb, UITheme.EMERALD if eff >= 0.9 else UITheme.AMBER)
	_content.add_child(pb)

	_add_kv(_content, "Local Customer Demand", FormatUtils.percent(float(fin.get("demand_factor", 1.0))), UITheme.CYAN)
	var cap_u: float = float(fin.get("capacity_utilization", 0.0))
	var dem_s: float = float(fin.get("demand_satisfaction", 1.0))
	_add_kv(_content, "Capacity Used / Demand Met", "%d%% / %d%%" % [int(round(cap_u * 100.0)), int(round(dem_s * 100.0))], UITheme.EMERALD if dem_s >= 0.92 else UITheme.AMBER)
	_add_kv(_content, "Supply Chain Eff.", FormatUtils.percent(float(fin.get("supply_efficiency", 1.0))), UITheme.CYAN)
	var sat_p: float = float(fin.get("saturation_penalty", 0.0))
	if sat_p > 0.005:
		_add_kv(_content, "District Saturation", "-%d%%" % int(round(sat_p * 100.0)), UITheme.AMBER)
	var riv_p: float = float(fin.get("rival_pressure", 0.0))
	if riv_p > 0.005:
		_add_kv(_content, "Rival Demand Pressure", "-%d%%" % int(round(riv_p * 100.0)), UITheme.ROSE)

	# Staff Management inline
	_content.add_child(UITheme.make_divider())
	var s_assigned: int = int(fin.get("staff_assigned", 0))
	var s_req: int = int(fin.get("staff_required", 0))
	_add_kv(_content, "Assigned Workforce", "%d / %d" % [s_assigned, s_req], UITheme.EMERALD if s_assigned >= s_req else UITheme.AMBER)

	if s_req > 0:
		var shb := HBoxContainer.new()
		shb.add_theme_constant_override("separation", 6)
		var add_btn := Button.new()
		add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idle_count: int = GameState.get_unassigned_employees().size()
		var max_staff: int = GameState.get_max_staff_for_plot(plot_id)
		var at_peak: bool = (max_staff > 0 and s_assigned >= max_staff)
		if at_peak:
			add_btn.text = "Peak Staffed (%d/%d)" % [s_assigned, max_staff]
			add_btn.disabled = true
			add_btn.tooltip_text = "Maximum effective staffing reached — upgrade building to expand team."
		else:
			add_btn.text = "+ Assign Idle (%d)" % idle_count if idle_count > 0 else "+ Quick Hire & Staff"
		UITheme.style_button(add_btn, UITheme.EMERALD, true, 12)
		add_btn.pressed.connect(func(): GameState.quick_hire_for_plot(plot_id))
		shb.add_child(add_btn)

		var rem_btn := Button.new()
		rem_btn.text = "-1"
		rem_btn.disabled = (s_assigned <= 0)
		UITheme.style_button(rem_btn, UITheme.AMBER, false, 12)
		rem_btn.pressed.connect(func(): GameState.unassign_one_from_plot(plot_id))
		shb.add_child(rem_btn)
		_content.add_child(shb)

	# Upgrade section
	_content.add_child(UITheme.make_divider())
	if lv < def.max_level:
		var disc: float = ProgressionManager.get_construction_discount()
		var up_cost: float = round(def.get_upgrade_cost(lv) * (1.0 - disc) / 50.0) * 50.0
		var next_ratio: float = def.get_level_revenue_mult(lv + 1) / def.get_level_revenue_mult(lv)
		var next_req: int = def.get_required_employees(lv + 1)
		var delta_emp: int = next_req - s_req
		var staff_note: String = " • Needs %d staff (+%d)" % [next_req, delta_emp] if delta_emp > 0 else ""
		var up_hint := UITheme.make_label("Lv.%d: +%d%% base rev%s" % [lv + 1, int(round((next_ratio - 1.0) * 100.0)), staff_note], 11, UITheme.TEXT_DIM)
		up_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(up_hint)

		var up_btn := Button.new()
		up_btn.text = "Upgrade to Lv.%d  (%s)" % [lv + 1, FormatUtils.money(up_cost)]
		up_btn.disabled = not GameState.can_afford(up_cost)
		UITheme.style_button(up_btn, UITheme.GOLD, true, 13)
		up_btn.pressed.connect(func(): GameState.upgrade_building(plot_id))
		_content.add_child(up_btn)
	else:
		_content.add_child(UITheme.make_badge("MAX LANDMARK ARCHITECTURE (LV.5)", UITheme.GOLD))

	# Assigned Team Mini-Roster right in Inspector (quick 1-click Train without switching menus!)
	var assigned_emps: Array[Dictionary] = GameState.get_employees_for_plot(plot_id)
	if not assigned_emps.is_empty():
		_content.add_child(UITheme.make_divider())
		_content.add_child(UITheme.make_label("ASSIGNED TEAM (%d)" % assigned_emps.size(), 11, UITheme.CYAN))
		var max_show: int = mini(4, assigned_emps.size())
		for i in range(max_show):
			var emp: Dictionary = assigned_emps[i]
			var ehb := HBoxContainer.new()
			ehb.add_theme_constant_override("separation", 6)
			var sk: int = int(emp["skill"])
			var rbonus: float = GameState.get_role_match_bonus(emp, def.category)
			var rtag: String = " [+%d%%]" % int(round(rbonus * 100.0)) if rbonus > 0.001 else ""
			var el := UITheme.make_label("%s (Lv.%d%s)" % [str(emp["name"]), sk, rtag], 11, UITheme.EMERALD if rbonus > 0.001 else UITheme.TEXT_MAIN)
			el.tooltip_text = "%s • %s/day" % [str(emp.get("role", "")), FormatUtils.money(float(emp["salary"]))]
			el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ehb.add_child(el)
			if sk < 5:
				var tcost: float = float(sk) * 650.0
				var tb := Button.new()
				tb.text = "Train %s" % FormatUtils.money(tcost)
				tb.disabled = not GameState.can_afford(tcost)
				UITheme.style_button(tb, UITheme.GOLD, false, 10)
				var cap_eid: String = str(emp["id"])
				tb.pressed.connect(func(): GameState.train_employee(cap_eid))
				ehb.add_child(tb)
			else:
				ehb.add_child(UITheme.make_badge("MAX", UITheme.GOLD))
			_content.add_child(ehb)
		if assigned_emps.size() > max_show:
			_content.add_child(UITheme.make_label("+%d more in Employees tab..." % (assigned_emps.size() - max_show), 10, UITheme.TEXT_DIM))

	# Synergy note
	var syn := UITheme.make_label("Synergy: " + def.synergy_hint, 11, UITheme.TEXT_DIM)
	syn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(syn)

	# Two-click demolish safeguard
	var refund: float = round(def.get_valuation(lv) * 0.45 / 50.0) * 50.0
	var demo_btn := Button.new()
	if _demolish_confirm_plot == plot_id:
		demo_btn.text = "CONFIRM DEMOLISH (+%s)" % FormatUtils.money(refund)
		UITheme.style_button(demo_btn, UITheme.ROSE, true, 11)
		demo_btn.pressed.connect(func():
			_demolish_confirm_plot = ""
			GameState.demolish_building(plot_id)
		)
	else:
		demo_btn.text = "Demolish Building (+%s salvage)" % FormatUtils.money(refund)
		UITheme.style_button(demo_btn, UITheme.ROSE, false, 11)
		demo_btn.pressed.connect(func():
			_demolish_confirm_plot = plot_id
			AudioManager.play("click")
			_rebuild(plot_id)
		)
	_content.add_child(demo_btn)
