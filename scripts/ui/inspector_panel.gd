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


func _ready() -> void:
	custom_minimum_size = Vector2(325, 0)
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

	GameState.selection_changed.connect(_on_selection_changed)
	GameState.economy_updated.connect(func(_snap: Dictionary): _dirty = true)
	GameState.building_constructed.connect(func(_p: String, _b: Dictionary): _refresh_if_visible())
	GameState.building_upgraded.connect(func(_p: String, _l: int): _refresh_if_visible())
	GameState.building_demolished.connect(func(_p: String): _refresh_if_visible())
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
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(30, 28)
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
	if preserve_scroll:
		call_deferred("_restore_scroll", prev_y)
	else:
		_scroll.scroll_vertical = 0


func _restore_scroll(y: int) -> void:
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = y


func _build_locked_district_inspector(did: String, dinfo: Dictionary) -> void:
	var dcol: Color = dinfo.get("color", UITheme.CYAN)
	_add_header(str(dinfo["name"]), "District Locked", dcol)
	var desc := UITheme.make_label(str(dinfo.get("description", "")), 12, UITheme.TEXT_MAIN)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(desc)

	var cost: float = float(dinfo.get("unlock_cost", 0.0))
	_add_kv(_content, "Unlock License", FormatUtils.money(cost), UITheme.GOLD)
	_add_kv(_content, "Specialization", "+%d%% %s" % [int(float(dinfo.get("bonus_pct", 0.0)) * 100.0), str(dinfo.get("bonus_category", ""))], dcol)

	var btn := Button.new()
	btn.text = "Unlock %s (%s)" % [str(dinfo["name"]), FormatUtils.money(cost)]
	btn.disabled = not GameState.can_afford(cost)
	UITheme.style_button(btn, dcol, true, 13)
	btn.pressed.connect(func(): GameState.unlock_district(did))
	_content.add_child(btn)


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

	# Status pill
	var status: String = str(fin.get("status", "Active"))
	var st_col: Color = UITheme.EMERALD
	if status.begins_with("Operating at Loss"):
		st_col = UITheme.ROSE
	elif status.begins_with("Understaffed") or status == "Supply Bottleneck":
		st_col = UITheme.AMBER
	elif status == "Booming":
		st_col = UITheme.CYAN

	var badge_row := HBoxContainer.new()
	badge_row.add_child(UITheme.make_badge(status, st_col))
	var dist_b: float = float(fin.get("district_bonus", 0.0))
	if dist_b > 0.01:
		badge_row.add_child(UITheme.make_badge("+%d%% District" % int(round(dist_b * 100.0)), UITheme.GOLD))
	_content.add_child(badge_row)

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

	# Efficiency gauges
	var eff: float = float(fin.get("overall_efficiency", 0.0))
	_add_kv(_content, "Overall Efficiency", FormatUtils.percent(eff), UITheme.EMERALD if eff >= 0.9 else UITheme.AMBER)
	var pb := ProgressBar.new()
	pb.max_value = 150.0
	pb.value = clampf(eff * 100.0, 0.0, 150.0)
	UITheme.style_progress(pb, UITheme.EMERALD if eff >= 0.9 else UITheme.AMBER)
	_content.add_child(pb)

	_add_kv(_content, "Customer Demand", FormatUtils.percent(float(fin.get("demand_factor", 1.0))), UITheme.CYAN)
	_add_kv(_content, "Supply Chain Eff.", FormatUtils.percent(float(fin.get("supply_efficiency", 1.0))), UITheme.CYAN)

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
			var el := UITheme.make_label("%s (Lv.%d)" % [str(emp["name"]), sk], 11, UITheme.TEXT_MAIN)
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
