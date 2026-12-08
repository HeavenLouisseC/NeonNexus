class_name ManagementPanels
extends PanelContainer

## Slide-over drawer hosting all 9 commercial management interfaces:
## Overview, Construction, Businesses, Employees, Economy, Research, Objectives, Statistics, Settings.

signal focus_world_requested(world_pos: Vector3)
signal return_to_menu_requested()
signal panel_closed()

var active_tab: String = ""

var _title_lbl: Label
var _subtitle_lbl: Label
var _close_btn: Button
var _scroll: ScrollContainer
var _body: VBoxContainer
var _build_category: String = "All"
var _biz_filter_category: String = "All"
var _biz_sort_mode: String = "profit" # "profit", "health", "level"
var _research_category: String = "All"
var _confirm_research_id: String = ""
var _confirm_rival_id: String = ""
var _dirty_timer: float = 0.0
var _needs_refresh: bool = false
var _is_portrait_mode: bool = false
var _is_touch_mode: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(0, 0)
	clip_contents = true
	UITheme.style_panel(self, UITheme.BG_PANEL, UITheme.BORDER_GLOW, 10, 14, 12)
	visible = false

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.add_theme_constant_override("separation", 1)
	_title_lbl = UITheme.make_label("EMPIRE MANAGEMENT", 18, UITheme.CYAN)
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl = UITheme.make_label("", 11, UITheme.TEXT_DIM)
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(_title_lbl)
	tvb.add_child(_subtitle_lbl)
	hdr.add_child(tvb)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UITheme.style_button(_close_btn, UITheme.ROSE, false, 12)
	_close_btn.pressed.connect(close_panel)
	hdr.add_child(_close_btn)
	root_vb.add_child(hdr)
	root_vb.add_child(UITheme.make_divider())

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(_scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)

	if PlatformManager != null:
		set_responsive_mode(PlatformManager.is_portrait(), PlatformManager.is_touch_ui_mode())
		PlatformManager.orientation_changed.connect(func(p: bool, _sz: Vector2): set_responsive_mode(p, PlatformManager.is_touch_ui_mode()))
		PlatformManager.platform_profile_changed.connect(func(): set_responsive_mode(PlatformManager.is_portrait(), PlatformManager.is_touch_ui_mode()))

	# Connect real-time state updates cleanly
	GameState.building_constructed.connect(func(_p: String, _b: Dictionary): _refresh_now())
	GameState.building_upgraded.connect(func(_p: String, _l: int): _refresh_now())
	GameState.building_demolished.connect(func(_p: String): _refresh_now())
	GameState.building_operations_changed.connect(func(_p: String): _refresh_now())
	GameState.district_unlocked.connect(func(_d: String): _refresh_now())
	GameState.employees_changed.connect(_refresh_now)
	GameState.candidates_changed.connect(_refresh_now)
	GameState.research_unlocked.connect(func(_r: String): _refresh_now())
	GameState.research_progress_changed.connect(func(_ar: Dictionary): _needs_refresh = true)
	GameState.progression_history_changed.connect(func(): _needs_refresh = true)
	GameState.objective_updated.connect(_refresh_now)
	GameState.achievement_unlocked.connect(func(_a: Dictionary): _refresh_now())
	GameState.stage_changed.connect(func(_s: int, _i: Dictionary): _refresh_now())
	GameState.rivals_updated.connect(_refresh_now)
	GameState.contracts_updated.connect(_refresh_now)
	GameState.market_event_changed.connect(func(_e: Dictionary): _refresh_now())
	GameState.day_completed.connect(func(_d: int, _s: Dictionary): _refresh_now())
	GameState.game_loaded.connect(_refresh_now)
	GameState.game_reset.connect(close_panel)
	GameState.economy_updated.connect(func(_s: Dictionary): _needs_refresh = true)


func _process(delta: float) -> void:
	if not visible or not _needs_refresh:
		return
	# Never interrupt active slider drags, dropdown selections, or static tabs!
	if active_tab == "settings" or active_tab == "employees":
		_needs_refresh = false
		return
	if Input.get_mouse_button_mask() != 0:
		return
	_dirty_timer += delta
	if _dirty_timer >= 2.0:
		_dirty_timer = 0.0
		_needs_refresh = false
		_rebuild(true)


func open_tab(tab_name: String) -> void:
	if visible and active_tab == tab_name:
		close_panel()
		return
	active_tab = tab_name
	_confirm_research_id = ""
	_confirm_rival_id = ""
	visible = true
	_dirty_timer = 0.0
	_needs_refresh = false
	_rebuild(false)


func close_panel() -> void:
	visible = false
	active_tab = ""
	panel_closed.emit()


func _refresh_now() -> void:
	if visible and not active_tab.is_empty():
		_dirty_timer = 0.0
		_needs_refresh = false
		_rebuild(true)


func _clear_body() -> void:
	for child in _body.get_children():
		child.queue_free()


func set_responsive_mode(portrait: bool, touch_ui: bool) -> void:
	var changed: bool = (_is_portrait_mode != portrait or _is_touch_mode != touch_ui)
	_is_portrait_mode = portrait
	_is_touch_mode = touch_ui
	custom_minimum_size = Vector2(0, 0) if portrait else Vector2(400, 0)
	if _close_btn != null:
		_close_btn.text = "Close" if touch_ui else "Close [Esc]"
		_close_btn.custom_minimum_size = Vector2(68, 44) if touch_ui else Vector2(0, 0)
	if _title_lbl != null:
		_title_lbl.add_theme_font_size_override("font_size", 16 if portrait else 18)
	if changed and visible and not active_tab.is_empty():
		_rebuild(true)


func _make_card(border_col: Color = UITheme.BORDER_SUBTLE) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_panel(pc, UITheme.BG_CARD, border_col, 8, 10 if _is_portrait_mode else 12, 10)
	return pc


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


func _rebuild(preserve_scroll: bool) -> void:
	var prev_scroll: int = _scroll.scroll_vertical if preserve_scroll else 0
	_clear_body()

	match active_tab:
		"overview":
			_title_lbl.text = "CITY OVERVIEW & EXPANSION"
			_subtitle_lbl.text = "Districts, Market Events, Corporate Contracts & Rival Acquisitions"
			_build_overview_tab()
		"construction":
			_title_lbl.text = "CONSTRUCTION CATALOG"
			_subtitle_lbl.text = "Select a business to preview and construct on any owned green plot"
			_build_construction_tab()
		"businesses":
			_title_lbl.text = "BUSINESS PORTFOLIO"
			_subtitle_lbl.text = "Monitor profitability, efficiency, staffing, and upgrades across all properties"
			_build_businesses_tab()
		"employees":
			_title_lbl.text = "WORKFORCE & TALENT"
			_subtitle_lbl.text = "Recruit specialists, assign staff to businesses, and train skill levels"
			_build_employees_tab()
		"economy":
			_title_lbl.text = "ECONOMY & FINANCIALS"
			_subtitle_lbl.text = "Live P&L statement, daily trends, supply chain health, and Nexus Credit Bank"
			_build_economy_tab()
		"research":
			_title_lbl.text = "RESEARCH & TECHNOLOGY"
			_subtitle_lbl.text = "Spend Cash & Research Points (%.0f RP available) to unlock permanent empire upgrades" % GameState.research_points
			_build_research_tab()
		"objectives":
			_title_lbl.text = "OBJECTIVES & ACHIEVEMENTS"
			_subtitle_lbl.text = "Complete strategic milestones to earn capital bonuses and Research Points"
			_build_objectives_tab()
		"statistics":
			_title_lbl.text = "EMPIRE STATISTICS"
			_subtitle_lbl.text = "Lifetime performance ledger and valuation breakdown"
			_build_statistics_tab()
		"settings":
			_title_lbl.text = "SETTINGS & SAVE MANAGEMENT"
			_subtitle_lbl.text = "Save/Load empire, audio, lighting, camera controls, and main menu"
			_build_settings_tab()

	if _is_touch_mode:
		UITheme.apply_touch_targets_recursive(_body, 44.0, true)
	if _is_portrait_mode:
		_wrap_labels_recursive(_body)

	if preserve_scroll:
		call_deferred("_restore_scroll", prev_scroll)
	else:
		_scroll.scroll_vertical = 0


func _wrap_labels_recursive(node: Node) -> void:
	if node is Label:
		var lbl: Label = node
		# Only wrap labels that aren't compact right-aligned KV values or badges
		var parent: Node = lbl.get_parent()
		if parent is VBoxContainer:
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif node is CheckButton:
		var chk: CheckButton = node
		chk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for child in node.get_children():
		_wrap_labels_recursive(child)


func _restore_scroll(y: int) -> void:
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = y


# ==============================================================================
# 1. CITY OVERVIEW
# ==============================================================================
func _build_overview_tab() -> void:
	var st_info: Dictionary = BusinessCatalog.get_stage_info(GameState.current_stage)
	var next_st: Dictionary = BusinessCatalog.get_stage_info(mini(6, GameState.current_stage + 1))

	# Empire Stage & Multi-Criteria Progression Checklist Card
	var stage_card := _make_card(st_info["color"])
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 5)
	stage_card.add_child(svb)
	svb.add_child(UITheme.make_label("Stage %d — %s" % [GameState.current_stage, st_info["title"]], 15, st_info["color"]))
	_add_kv(svb, "Empire Valuation", FormatUtils.money(GameState.get_total_valuation()), UITheme.GOLD)
	_add_kv(svb, "Active Businesses / Sectors", "%d / 48 Plots  •  %d / %d Categories" % [GameState.buildings.size(), GameState.count_distinct_categories(), BusinessCatalog.CATEGORIES.size()], UITheme.CYAN)
	if GameState.current_stage < 6:
		var reqs: Array[Dictionary] = ProgressionManager.get_stage_requirements_status(GameState.current_stage + 1)
		svb.add_child(UITheme.make_divider())
		var ns_lbl := UITheme.make_label("Next Stage: %s — Unlocks %s" % [str(next_st["title"]), str(next_st["unlock_summary"])], 11, UITheme.TEXT_MAIN)
		ns_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ns_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svb.add_child(ns_lbl)
		for r in reqs:
			var met: bool = bool(r["met"])
			var cur_s: String = FormatUtils.money(float(r["current"])) if bool(r["is_currency"]) else "%.0f" % float(r["current"])
			var tgt_s: String = FormatUtils.money(float(r["target"])) if bool(r["is_currency"]) else "%.0f" % float(r["target"])
			_add_kv(svb, ("  [OK] " if met else "  [  ] ") + str(r["label"]), "%s / %s" % [cur_s, tgt_s], UITheme.EMERALD if met else UITheme.TEXT_DIM)
	else:
		svb.add_child(UITheme.make_badge("MAXIMUM EMPIRE PRESTIGE ACHIEVED", UITheme.GOLD))
	_body.add_child(stage_card)

	# Active Market Event Banner
	var ev: Dictionary = GameState.active_event
	var ev_card := _make_card(UITheme.PURPLE if not ev.is_empty() else UITheme.BORDER_SUBTLE)
	var evb := VBoxContainer.new()
	ev_card.add_child(evb)
	if ev.is_empty():
		evb.add_child(UITheme.make_label("Market Climate: Stable Economy", 13, UITheme.CYAN))
		evb.add_child(UITheme.make_label("Normal demand and operating costs across Neon Nexus. Watch for upcoming market shifts!", 11, UITheme.TEXT_DIM))
	else:
		evb.add_child(UITheme.make_label("ACTIVE MARKET EVENT: %s (%d days left)" % [ev["title"], int(ev.get("remaining_days", 1))], 13, UITheme.GOLD))
		var ed := UITheme.make_label(str(ev["desc"]), 12, UITheme.TEXT_MAIN)
		ed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		evb.add_child(ed)
	_body.add_child(ev_card)

	# City Districts & Strategic Expansion Telemetry
	_body.add_child(UITheme.make_label("CITY DISTRICTS & LAND EXPANSION", 13, UITheme.CYAN))
	var dist_centers: Dictionary = {
		"neon_quarter": Vector3(-18.0, 0.0, 16.0),
		"harbor_industrial": Vector3(-18.0, 0.0, -16.0),
		"midtown_commerce": Vector3(18.0, 0.0, 16.0),
		"apex_spire": Vector3(18.0, 0.0, -16.0),
	}
	for did in ["neon_quarter", "harbor_industrial", "midtown_commerce", "apex_spire"]:
		var dinfo: Dictionary = BusinessCatalog.get_district(did)
		var dsum: Dictionary = GameState.get_district_summary(did)
		var unlocked: bool = bool(dsum["unlocked"])
		var dcol: Color = dinfo["color"]
		var card := _make_card(dcol if unlocked else UITheme.BORDER_SUBTLE)
		var hb: BoxContainer = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8 if _is_portrait_mode else 10)
		card.add_child(hb)

		var lvb := VBoxContainer.new()
		lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvb.add_theme_constant_override("separation", 2)
		var min_st: int = int(dinfo.get("min_stage", 1))
		lvb.add_child(UITheme.make_label("%s — %s (Stage %d+)" % [dinfo["name"], dinfo["subtitle"], min_st], 13, dcol))
		var dd := UITheme.make_label(str(dinfo["description"]), 11, UITheme.TEXT_DIM)
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lvb.add_child(dd)
		if unlocked:
			var pl := UITheme.make_label("Plots: %d Owned (%d Built, %d Open) • %d For Sale • Rev: %s/d" % [
				int(dsum["owned_plots"]), int(dsum["occupied_plots"]), int(dsum["empty_owned_plots"]),
				int(dsum["available_plots"]), FormatUtils.money(float(dsum["daily_revenue"]))
			], 11, UITheme.TEXT_MAIN)
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lvb.add_child(pl)
		else:
			var ll := UITheme.make_label("12 Commercial Plots • License: %s • Requires Stage %d" % [
				FormatUtils.money(float(dinfo["unlock_cost"])), min_st
			], 11, UITheme.AMBER if GameState.current_stage < min_st else UITheme.TEXT_DIM)
			ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lvb.add_child(ll)
		hb.add_child(lvb)

		var btn := Button.new()
		if unlocked:
			btn.text = "View District"
			UITheme.style_button(btn, dcol, false, 12)
			var target_pos: Vector3 = dist_centers[did]
			btn.pressed.connect(func():
				AudioManager.play("click")
				focus_world_requested.emit(target_pos)
			)
		else:
			var dcheck: Dictionary = GameState.can_unlock_district(did)
			var cost: float = float(dinfo["unlock_cost"])
			btn.text = "Unlock %s" % FormatUtils.money(cost)
			btn.disabled = not bool(dcheck["ok"])
			if not bool(dcheck["ok"]):
				btn.tooltip_text = str(dcheck["reason"])
			UITheme.style_button(btn, dcol, true, 12)
			var cap_did: String = did
			btn.pressed.connect(func(): GameState.unlock_district(cap_did))
		hb.add_child(btn)
		_body.add_child(card)

	# Special Business Contracts
	_body.add_child(UITheme.make_label("SPECIAL BUSINESS CONTRACTS", 13, UITheme.CYAN))
	if GameState.active_contracts.is_empty():
		_body.add_child(UITheme.make_label("Construct your first business to start receiving lucrative city contracts!", 12, UITheme.TEXT_DIM))
	else:
		for c in GameState.active_contracts:
			var c_card := _make_card(UITheme.GOLD if bool(c["accepted"]) else UITheme.BORDER_SUBTLE)
			var cvb := VBoxContainer.new()
			cvb.add_theme_constant_override("separation", 4)
			c_card.add_child(cvb)
			var chb: Container = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
			var cl := UITheme.make_label(str(c["title"]), 13, UITheme.GOLD)
			cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chb.add_child(cl)
			chb.add_child(UITheme.make_badge("Reward: %s + %d RP" % [FormatUtils.money(float(c["reward_cash"])), int(c["reward_rp"])], UITheme.EMERALD))
			cvb.add_child(chb)
			var tgt: float = float(c["target_revenue"])
			var prg: float = float(c["progress"])
			cvb.add_child(UITheme.make_label("Generate %s revenue within %d days." % [FormatUtils.money(tgt), int(c["days_left"])], 11, UITheme.TEXT_DIM))
			if bool(c["accepted"]):
				var pb := ProgressBar.new()
				pb.max_value = maxf(1.0, tgt)
				pb.value = clampf(prg, 0.0, tgt)
				UITheme.style_progress(pb, UITheme.EMERALD)
				cvb.add_child(pb)
				cvb.add_child(UITheme.make_label("Progress: %s / %s" % [FormatUtils.money(prg), FormatUtils.money(tgt)], 11, UITheme.EMERALD))
			else:
				var acc := Button.new()
				acc.text = "Accept Contract"
				UITheme.style_button(acc, UITheme.GOLD, true, 12)
				var cid: String = str(c["id"])
				acc.pressed.connect(func(): ProgressionManager.accept_contract(cid))
				cvb.add_child(acc)
			_body.add_child(c_card)

	# Rival Corporations Leaderboard, Strategy Profiles, Market Share & Hostile Takeovers
	_body.add_child(UITheme.make_label("CORPORATE RIVALS & MARKET COMPETITION", 13, UITheme.CYAN))
	for rv in GameState.rivals:
		var acq: bool = bool(rv.get("acquired", false))
		var rid: String = str(rv["id"])
		var r_card := _make_card(UITheme.EMERALD if acq else UITheme.BORDER_SUBTLE)
		var rvb := VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 4)
		r_card.add_child(rvb)

		var top_hb: Container = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
		var r_title := UITheme.make_label("%s  (%s)" % [rv["name"], rv["sector"]], 13, UITheme.EMERALD if acq else UITheme.TEXT_MAIN)
		r_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hb.add_child(r_title)
		var tier_lbl: String = "ACQUIRED" if acq else "%s • %s" % [str(rv.get("strategy", "Competitor")), str(rv.get("presence_tier", "Steady"))]
		top_hb.add_child(UITheme.make_badge(tier_lbl, UITheme.EMERALD if acq else UITheme.AMBER))
		rvb.add_child(top_hb)

		var sdesc := UITheme.make_label(str(rv.get("strategy_desc", "")), 11, UITheme.TEXT_DIM)
		sdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rvb.add_child(sdesc)

		var p_share: float = float(rv.get("player_share", 0.0))
		var press: float = float(rv.get("active_pressure", 0.0))
		var buyout_cost: float = float(rv["valuation"]) * EconomyConfig.RIVAL_BUYOUT_MULT
		_add_kv(rvb, "Valuation / Sector Pressure", "%s  •  %s" % [
			FormatUtils.money(float(rv["valuation"])),
			"Eliminated (+%d%% Bonus Active)" % int(float(rv["buyout_bonus"]) * 100.0) if acq else "-%d%% %s Demand" % [int(round(press * 100.0)), str(rv["sector"])]
		], UITheme.EMERALD if acq else UITheme.ROSE)
		if not acq:
			_add_kv(rvb, "Your %s Market Share" % str(rv["sector"]), "%d%%" % int(round(p_share * 100.0)), UITheme.CYAN)
			var spb := ProgressBar.new()
			spb.max_value = 100.0
			spb.value = clampf(p_share * 100.0, 0.0, 100.0)
			UITheme.style_progress(spb, UITheme.CYAN)
			rvb.add_child(spb)

			var bbtn := Button.new()
			var needs_confirm: bool = (buyout_cost >= 100000.0)
			if needs_confirm and _confirm_rival_id == rid:
				bbtn.text = "CONFIRM ACQUISITION (%s) -> +%d%% %s" % [FormatUtils.money(buyout_cost), int(float(rv["buyout_bonus"]) * 100.0), str(rv["sector"])]
				UITheme.style_button(bbtn, UITheme.EMERALD, true, 11)
				bbtn.pressed.connect(func():
					_confirm_rival_id = ""
					ProgressionManager.buyout_rival(rid)
				)
			else:
				bbtn.text = "Acquire %s (%s) • +%d%% %s" % [str(rv["name"]), FormatUtils.money(buyout_cost), int(float(rv["buyout_bonus"]) * 100.0), str(rv["sector"])]
				bbtn.disabled = not GameState.can_afford(buyout_cost)
				UITheme.style_button(bbtn, UITheme.GOLD, true, 11)
				bbtn.pressed.connect(func():
					if needs_confirm:
						_confirm_rival_id = rid
						AudioManager.play("click")
						_rebuild(true)
					else:
						ProgressionManager.buyout_rival(rid)
				)
			rvb.add_child(bbtn)
		_body.add_child(r_card)

	if not GameState.rival_feed.is_empty():
		var rf_card := _make_card()
		var rfvb := VBoxContainer.new()
		rfvb.add_theme_constant_override("separation", 3)
		rf_card.add_child(rfvb)
		rfvb.add_child(UITheme.make_label("RECENT COMPETITIVE DEVELOPMENTS", 11, UITheme.AMBER))
		var start_i: int = maxi(0, GameState.rival_feed.size() - 4)
		for fi in range(GameState.rival_feed.size() - 1, start_i - 1, -1):
			var fl := UITheme.make_label("• " + str(GameState.rival_feed[fi]), 11, UITheme.TEXT_DIM)
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rfvb.add_child(fl)
		_body.add_child(rf_card)


# ==============================================================================
# 2. CONSTRUCTION CATALOG
# ==============================================================================
func _build_construction_tab() -> void:
	# Category Filter Pills
	var cats := HFlowContainer.new()
	cats.add_theme_constant_override("h_separation", 6)
	cats.add_theme_constant_override("v_separation", 6)
	var all_cats: Array[String] = ["All"]
	all_cats.append_array(BusinessCatalog.CATEGORIES)
	for c in all_cats:
		var btn := Button.new()
		btn.text = c
		var is_sel: bool = (_build_category == c)
		var col: Color = BusinessCatalog.CATEGORY_COLORS.get(c, UITheme.CYAN)
		UITheme.style_button(btn, col, is_sel, 11)
		var cap_c: String = c
		btn.pressed.connect(func():
			AudioManager.play("click")
			_build_category = cap_c
			_rebuild(false)
		)
		cats.add_child(btn)
	_body.add_child(cats)

	# Check if player already has an empty owned plot selected
	var sel_pid: String = GameState.selected_plot_id
	var has_empty_sel: bool = (not sel_pid.is_empty() and GameState.plots.has(sel_pid) and bool(GameState.plots[sel_pid]["owned"]) and not GameState.buildings.has(sel_pid))

	var defs: Array[BusinessDefinition] = BusinessCatalog.get_by_category(_build_category)
	for def in defs:
		var stage_ok: bool = (def.unlock_stage <= GameState.current_stage)
		var res_ok: bool = (def.required_research.is_empty() or GameState.has_research(def.required_research))
		var cost: float = GameState.get_effective_construction_cost(def)
		var affordable: bool = GameState.can_afford(cost)
		var unlocked: bool = stage_ok and res_ok

		var card := _make_card(def.neon_color if unlocked else UITheme.BORDER_SUBTLE)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 6)
		top.add_theme_constant_override("v_separation", 4)
		var nl := UITheme.make_label(def.display_name, 14, def.neon_color if unlocked else UITheme.TEXT_DIM)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nl)
		top.add_child(UITheme.make_badge(def.category, BusinessCatalog.CATEGORY_COLORS.get(def.category, UITheme.CYAN)))
		top.add_child(UITheme.make_badge(FormatUtils.money(cost), UITheme.GOLD if affordable else UITheme.ROSE))
		vb.add_child(top)

		var dl := UITheme.make_label(def.description, 11, UITheme.TEXT_MAIN if unlocked else UITheme.TEXT_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(dl)

		var stats := UITheme.make_label(
			"Base Rev: %s/d  •  Maint: %s/d  •  Staff: %d  •  %s" % [
				FormatUtils.money(def.base_revenue), FormatUtils.money(def.base_maintenance), def.employees_required, def.synergy_hint
			], 11, UITheme.TEXT_DIM
		)
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(stats)

		var act_row := HFlowContainer.new()
		act_row.add_theme_constant_override("h_separation", 8)
		act_row.add_theme_constant_override("v_separation", 6)
		var built_cnt: int = GameState.count_buildings_of_type(def.id)
		var at_limit: bool = (def.max_instances > 0 and built_cnt >= def.max_instances)
		if not stage_ok:
			var sinfo: Dictionary = BusinessCatalog.get_stage_info(def.unlock_stage)
			act_row.add_child(UITheme.make_badge("Unlocks at Stage %d (%s)" % [def.unlock_stage, sinfo["title"]], UITheme.AMBER))
		elif not res_ok:
			act_row.add_child(UITheme.make_badge("Requires Research: %s" % def.required_research, UITheme.PURPLE))
		elif at_limit:
			act_row.add_child(UITheme.make_badge("FLAGSHIP LIMIT REACHED (%d/%d)" % [built_cnt, def.max_instances], UITheme.GOLD))
		else:
			if def.max_instances > 0:
				act_row.add_child(UITheme.make_badge("Landmark %d/%d" % [built_cnt, def.max_instances], UITheme.GOLD))
			var place_btn := Button.new()
			place_btn.text = "Place in City"
			place_btn.disabled = not affordable
			UITheme.style_button(place_btn, def.neon_color, true, 12)
			var cap_id: String = def.id
			place_btn.pressed.connect(func():
				AudioManager.play("click")
				GameState.set_placement_mode(cap_id)
				close_panel()
			)
			act_row.add_child(place_btn)

			if has_empty_sel:
				var direct_btn := Button.new()
				direct_btn.text = "Build on Selected Plot"
				direct_btn.disabled = not affordable
				UITheme.style_button(direct_btn, UITheme.EMERALD, true, 12)
				direct_btn.pressed.connect(func():
					if GameState.construct_building(sel_pid, cap_id):
						close_panel()
				)
				act_row.add_child(direct_btn)
		vb.add_child(act_row)
		_body.add_child(card)


# ==============================================================================
# 3. BUSINESSES LEDGER
# ==============================================================================
func _build_businesses_tab() -> void:
	if GameState.buildings.is_empty():
		var empty_card := _make_card()
		var evb := VBoxContainer.new()
		empty_card.add_child(evb)
		evb.add_child(UITheme.make_label("No businesses constructed yet!", 14, UITheme.AMBER))
		evb.add_child(UITheme.make_label("Click your green Starter Plot or open Construction to launch your first venture.", 12, UITheme.TEXT_DIM))
		var go_btn := Button.new()
		go_btn.text = "Open Construction Catalog"
		UITheme.style_button(go_btn, UITheme.CYAN, true, 12)
		go_btn.pressed.connect(func(): open_tab("construction"))
		evb.add_child(go_btn)
		_body.add_child(empty_card)
		return

	var snap: Dictionary = GameState.last_economy_snapshot
	var per_b: Dictionary = snap.get("per_building", {})

	# Portfolio Health Summary Card
	var open_cnt: int = 0
	var paused_cnt: int = 0
	var losing_cnt: int = 0
	var health_sum: int = 0
	var rows: Array[Dictionary] = []
	for pid in GameState.buildings:
		var b: Dictionary = GameState.buildings[pid]
		var def: BusinessDefinition = BusinessCatalog.get_definition(str(b["business_id"]))
		if def == null:
			continue
		var fin: Dictionary = per_b.get(pid, EconomyManager.calculate_building_financials(pid))
		if bool(fin.get("is_open", true)):
			open_cnt += 1
		else:
			paused_cnt += 1
		if float(fin.get("daily_profit", 0.0)) < 0.0:
			losing_cnt += 1
		health_sum += int(fin.get("health_score", 70))
		if _biz_filter_category == "All" or def.category == _biz_filter_category:
			rows.append({"pid": pid, "b": b, "def": def, "fin": fin})

	var sum_card := _make_card(UITheme.CYAN)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 3)
	sum_card.add_child(svb)
	var avg_h: int = int(round(float(health_sum) / float(maxi(1, GameState.buildings.size()))))
	_add_kv(svb, "Portfolio Operations", "%d Open  •  %d Paused  •  %d Losing" % [open_cnt, paused_cnt, losing_cnt], UITheme.AMBER if losing_cnt > 0 else UITheme.EMERALD)
	_add_kv(svb, "Average Business Health", "%d / 100" % avg_h, UITheme.EMERALD if avg_h >= 70 else UITheme.AMBER)
	_body.add_child(sum_card)

	# Category Filter + Sort Controls
	var filter_row := HFlowContainer.new()
	filter_row.add_theme_constant_override("h_separation", 5)
	filter_row.add_theme_constant_override("v_separation", 5)
	var all_cats: Array[String] = ["All"]
	all_cats.append_array(BusinessCatalog.CATEGORIES)
	for c in all_cats:
		var fbtn := Button.new()
		fbtn.text = c
		UITheme.style_button(fbtn, BusinessCatalog.CATEGORY_COLORS.get(c, UITheme.CYAN), _biz_filter_category == c, 10)
		var cap_c: String = c
		fbtn.pressed.connect(func():
			AudioManager.play("click")
			_biz_filter_category = cap_c
			_rebuild(false)
		)
		filter_row.add_child(fbtn)
	_body.add_child(filter_row)

	var sort_hb := HFlowContainer.new()
	sort_hb.add_theme_constant_override("h_separation", 6)
	sort_hb.add_theme_constant_override("v_separation", 6)
	sort_hb.add_child(UITheme.make_label("Sort by:", 11, UITheme.TEXT_DIM))
	for sm in [{"id": "profit", "lbl": "Profit"}, {"id": "health", "lbl": "Health (Low First)"}, {"id": "level", "lbl": "Level"}]:
		var sbtn := Button.new()
		sbtn.text = str(sm["lbl"])
		UITheme.style_button(sbtn, UITheme.GOLD, _biz_sort_mode == str(sm["id"]), 10)
		var cap_sm: String = str(sm["id"])
		sbtn.pressed.connect(func():
			AudioManager.play("click")
			_biz_sort_mode = cap_sm
			_rebuild(false)
		)
		sort_hb.add_child(sbtn)
	_body.add_child(sort_hb)

	rows.sort_custom(func(a: Dictionary, b_item: Dictionary) -> bool:
		var fa: Dictionary = a["fin"]
		var fb: Dictionary = b_item["fin"]
		if _biz_sort_mode == "health":
			return int(fa.get("health_score", 100)) < int(fb.get("health_score", 100))
		elif _biz_sort_mode == "level":
			return int(a["b"]["level"]) > int(b_item["b"]["level"])
		return float(fa.get("daily_profit", 0.0)) > float(fb.get("daily_profit", 0.0))
	)

	if rows.is_empty():
		_body.add_child(UITheme.make_label("No businesses in category '%s'." % _biz_filter_category, 12, UITheme.TEXT_DIM))
		return

	for row in rows:
		var pid: String = str(row["pid"])
		var b: Dictionary = row["b"]
		var def: BusinessDefinition = row["def"]
		var fin: Dictionary = row["fin"]
		var prof: float = float(fin.get("daily_profit", 0.0))
		var lv: int = int(b["level"])
		var is_open: bool = bool(fin.get("is_open", true))
		var h_score: int = int(fin.get("health_score", 100))
		var h_col: Color = UITheme.TEXT_DIM if not is_open else (UITheme.EMERALD if h_score >= 70 else (UITheme.AMBER if h_score >= 45 else UITheme.ROSE))

		var card := _make_card(def.neon_color if is_open else UITheme.BORDER_SUBTLE)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 6)
		top.add_theme_constant_override("v_separation", 4)
		var title := UITheme.make_label("%s  (Lv.%d • %s)" % [def.display_name, lv, str(fin.get("pricing_name", "Standard"))], 13, def.neon_color if is_open else UITheme.TEXT_DIM)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		top.add_child(UITheme.make_badge("H:%d" % h_score, h_col))
		top.add_child(UITheme.make_badge(str(fin.get("status", "Active")), UITheme.TEXT_DIM if not is_open else (UITheme.EMERALD if prof >= 0.0 else UITheme.ROSE)))
		vb.add_child(top)

		_add_kv(vb, "Rev / Exp / Net Profit", "%s  /  -%s  /  %s" % [
			FormatUtils.money(float(fin.get("daily_revenue", 0.0))),
			FormatUtils.money(float(fin.get("daily_expenses", 0.0))),
			FormatUtils.money_signed(prof),
		], UITheme.EMERALD if prof >= 0.0 else UITheme.ROSE)
		_add_kv(vb, "Staff / Demand / Cap. Used", "%d/%d Staff  •  %s Dem.  •  %d%% Cap." % [
			int(fin.get("staff_assigned", 0)), int(fin.get("staff_required", 0)),
			FormatUtils.percent(float(fin.get("demand_factor", 1.0))),
			int(round(float(fin.get("capacity_utilization", 0.0)) * 100.0))
		], UITheme.CYAN)
		var diag_l := UITheme.make_label(str(fin.get("diagnosis", "")), 11, h_col)
		diag_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(diag_l)

		var btn_row := HFlowContainer.new()
		btn_row.add_theme_constant_override("h_separation", 6)
		btn_row.add_theme_constant_override("v_separation", 6)
		var focus_btn := Button.new()
		focus_btn.text = "Inspect"
		UITheme.style_button(focus_btn, UITheme.CYAN, false, 11)
		var cap_pid: String = pid
		focus_btn.pressed.connect(func():
			AudioManager.play("click")
			GameState.select_plot(cap_pid)
			if GameState.plots.has(cap_pid):
				focus_world_requested.emit(GameState.plots[cap_pid]["position"])
			close_panel()
		)
		btn_row.add_child(focus_btn)

		var open_btn := Button.new()
		open_btn.text = "Pause" if is_open else "Resume"
		UITheme.style_button(open_btn, UITheme.AMBER if is_open else UITheme.EMERALD, not is_open, 11)
		var cap_open: bool = is_open
		open_btn.pressed.connect(func(): GameState.set_building_open(cap_pid, not cap_open))
		btn_row.add_child(open_btn)

		var staff_btn := Button.new()
		staff_btn.text = "+ Staff"
		UITheme.style_button(staff_btn, UITheme.EMERALD, false, 11)
		staff_btn.pressed.connect(func(): GameState.quick_hire_for_plot(cap_pid))
		btn_row.add_child(staff_btn)

		if lv < def.max_level:
			var up_cost: float = round(def.get_upgrade_cost(lv) * (1.0 - ProgressionManager.get_construction_discount()) / 50.0) * 50.0
			var up_btn := Button.new()
			up_btn.text = "Upgrade (%s)" % FormatUtils.money(up_cost)
			up_btn.disabled = not GameState.can_afford(up_cost)
			UITheme.style_button(up_btn, UITheme.GOLD, true, 11)
			up_btn.pressed.connect(func(): GameState.upgrade_building(cap_pid))
			btn_row.add_child(up_btn)
		vb.add_child(btn_row)
		_body.add_child(card)


# ==============================================================================
# 4. EMPLOYEES & RECRUITMENT
# ==============================================================================
func _build_employees_tab() -> void:
	var cap: int = GameState.get_workforce_capacity()
	var total_emp: int = GameState.employees.size()
	var idle_emp: int = GameState.get_unassigned_employees().size()

	# Workforce & Payroll Impact Summary
	var snap: Dictionary = GameState.last_economy_snapshot
	var total_payroll: float = float(snap.get("salaries", 0.0))
	var idle_payroll: float = float(snap.get("idle_salaries", 0.0))
	var role_matches: int = GameState.count_role_matched_employees()
	var sum_card := _make_card(UITheme.CYAN)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 3)
	sum_card.add_child(svb)
	_add_kv(svb, "Workforce Capacity", "%d / %d Employed (%d Idle)" % [total_emp, cap, idle_emp], UITheme.CYAN)
	_add_kv(svb, "Daily Payroll / Idle Wages", "-%s/d  (%s/d Idle)" % [FormatUtils.money(total_payroll), FormatUtils.money(idle_payroll)], UITheme.AMBER if idle_payroll > 0.0 else UITheme.TEXT_MAIN)
	_add_kv(svb, "Role-Matched Specialists", "%d / %d (+12%% Sector / +8%% Mgr Bonus)" % [role_matches, total_emp], UITheme.EMERALD if role_matches > 0 else UITheme.TEXT_DIM)
	var pb := ProgressBar.new()
	pb.max_value = maxf(1.0, float(cap))
	pb.value = float(total_emp)
	UITheme.style_progress(pb, UITheme.EMERALD if total_emp < cap else UITheme.AMBER)
	svb.add_child(pb)
	var tip_l := UITheme.make_label("Tip: Match employee roles to business sectors for +12% productivity; build Neon Residences for capacity.", 11, UITheme.TEXT_DIM)
	tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_child(tip_l)
	_body.add_child(sum_card)

	# Recruitment Pool Header
	var rhb: BoxContainer = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
	rhb.add_theme_constant_override("separation", 6)
	var rl := UITheme.make_label("RECRUITMENT MARKETPLACE", 13, UITheme.EMERALD)
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhb.add_child(rl)
	var ref_btn := Button.new()
	ref_btn.text = "Refresh Candidates ($250)"
	ref_btn.disabled = not GameState.can_afford(250.0)
	UITheme.style_button(ref_btn, UITheme.CYAN, false, 11)
	ref_btn.pressed.connect(func():
		if GameState.spend_cash(250.0, false):
			AudioManager.play("click")
			GameState.refresh_candidates(true)
	)
	rhb.add_child(ref_btn)
	_body.add_child(rhb)

	# Candidate cards
	for i in range(GameState.candidates.size()):
		var c: Dictionary = GameState.candidates[i]
		var card := _make_card()
		var hb: BoxContainer = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)
		var lvb := VBoxContainer.new()
		lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c_sectors: Array = EconomyConfig.ROLE_SECTOR_MATCH.get(str(c["role"]), [])
		var spec_txt: String = "Universal +8%" if c_sectors.has("ALL") else ("Best in: " + "/".join(PackedStringArray(c_sectors)) + " (+12%)")
		lvb.add_child(UITheme.make_label("%s  •  %s" % [c["name"], c["role"]], 13, UITheme.TEXT_MAIN))
		var meta_l := UITheme.make_label("Skill Lv.%d (%d%% Prod.)  •  %s  •  %s/day" % [
			int(c["skill"]), int(round(float(c["productivity"]) * 100.0)), spec_txt, FormatUtils.money(float(c["salary"]))
		], 11, UITheme.TEXT_DIM)
		meta_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lvb.add_child(meta_l)
		hb.add_child(lvb)

		var hire_btn := Button.new()
		var hcost: float = float(c["hire_cost"])
		hire_btn.text = "Hire (%s)" % FormatUtils.money(hcost)
		hire_btn.disabled = (total_emp >= cap) or not GameState.can_afford(hcost)
		UITheme.style_button(hire_btn, UITheme.EMERALD, true, 12)
		var cap_idx: int = i
		hire_btn.pressed.connect(func():
			# Auto-assign to first understaffed business if one exists!
			var target_pid: String = ""
			for pid in GameState.buildings:
				var def: BusinessDefinition = BusinessCatalog.get_definition(str(GameState.buildings[pid]["business_id"]))
				if def != null and GameState.get_employees_for_plot(pid).size() < def.get_required_employees(int(GameState.buildings[pid]["level"])):
					target_pid = pid
					break
			GameState.hire_candidate(cap_idx, target_pid)
		)
		hb.add_child(hire_btn)
		_body.add_child(card)

	# Active Staff Roster
	_body.add_child(UITheme.make_label("EMPLOYED ROSTER (%d)" % total_emp, 13, UITheme.CYAN))
	if GameState.employees.is_empty():
		_body.add_child(UITheme.make_label("No employees hired yet. Recruit candidates above!", 12, UITheme.TEXT_DIM))
	else:
		# Build list of owned businesses for assignment dropdown
		var biz_ids: Array[String] = [""]
		var biz_names: Array[String] = ["Unassigned (Idle)"]
		for pid in GameState.buildings:
			var def: BusinessDefinition = BusinessCatalog.get_definition(str(GameState.buildings[pid]["business_id"]))
			if def != null:
				var blv: int = int(GameState.buildings[pid]["level"])
				var cur_s: int = GameState.get_employees_for_plot(pid).size()
				var req_s: int = def.get_required_employees(blv)
				biz_ids.append(pid)
				biz_names.append("%s Lv.%d [%d/%d staff]" % [def.display_name, blv, cur_s, req_s])

		for emp in GameState.employees:
			var card := _make_card()
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 5)
			card.add_child(vb)

			var top := HBoxContainer.new()
			var assigned_pid: String = str(emp["assigned_plot_id"])
			var match_badge_txt: String = ""
			var match_col: Color = UITheme.TEXT_DIM
			if not assigned_pid.is_empty() and GameState.buildings.has(assigned_pid):
				var bdef: BusinessDefinition = BusinessCatalog.get_definition(str(GameState.buildings[assigned_pid]["business_id"]))
				if bdef != null:
					var rbonus: float = GameState.get_role_match_bonus(emp, bdef.category)
					if rbonus > 0.001:
						match_badge_txt = "+%d%% MATCH" % int(round(rbonus * 100.0))
						match_col = UITheme.EMERALD
			var el := UITheme.make_label("%s • %s (Lv.%d)" % [emp["name"], str(emp.get("role", "")), int(emp["skill"])], 12, UITheme.TEXT_MAIN)
			el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(el)
			if not match_badge_txt.is_empty():
				top.add_child(UITheme.make_badge(match_badge_txt, match_col))
			top.add_child(UITheme.make_label("%s/day" % FormatUtils.money(float(emp["salary"])), 12, UITheme.ROSE))
			vb.add_child(top)

			var act: BoxContainer = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
			act.add_theme_constant_override("separation", 6)
			var opt := OptionButton.new()
			opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var cur_assigned: String = str(emp["assigned_plot_id"])
			var sel_idx: int = 0
			for bi in range(biz_ids.size()):
				opt.add_item(biz_names[bi], bi)
				if biz_ids[bi] == cur_assigned:
					sel_idx = bi
			opt.selected = sel_idx
			var cap_eid: String = str(emp["id"])
			opt.item_selected.connect(func(idx: int):
				if idx >= 0 and idx < biz_ids.size():
					GameState.assign_employee(cap_eid, biz_ids[idx])
			)
			act.add_child(opt)

			var sub_btns: HBoxContainer = HBoxContainer.new() if _is_portrait_mode else null
			if sub_btns != null:
				sub_btns.add_theme_constant_override("separation", 6)
				act.add_child(sub_btns)

			var sk: int = int(emp["skill"])
			var tr_btn := Button.new()
			if _is_portrait_mode:
				tr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if sk < 5:
				var tcost: float = float(sk) * 650.0
				tr_btn.text = "Train (%s)" % FormatUtils.money(tcost)
				tr_btn.disabled = not GameState.can_afford(tcost)
				UITheme.style_button(tr_btn, UITheme.GOLD, false, 11)
				tr_btn.pressed.connect(func(): GameState.train_employee(cap_eid))
			else:
				tr_btn.text = "MAX SKILL"
				tr_btn.disabled = true
				UITheme.style_button(tr_btn, UITheme.GOLD, false, 11)
			(sub_btns if sub_btns != null else act).add_child(tr_btn)

			var fire_btn := Button.new()
			fire_btn.text = "Fire"
			UITheme.style_button(fire_btn, UITheme.ROSE, false, 11)
			fire_btn.pressed.connect(func(): GameState.fire_employee(cap_eid))
			(sub_btns if sub_btns != null else act).add_child(fire_btn)
			vb.add_child(act)
			_body.add_child(card)


# ==============================================================================
# 5. ECONOMY, CHARTS & LOANS
# ==============================================================================
func _build_economy_tab() -> void:
	var snap: Dictionary = GameState.last_economy_snapshot
	var cf: Dictionary = snap.get("city_factors", {})

	# Daily P&L Statement
	var pl_card := _make_card(UITheme.CYAN)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 3)
	pl_card.add_child(pvb)
	pvb.add_child(UITheme.make_label("DAILY PROFIT & LOSS STATEMENT", 13, UITheme.CYAN))
	var rev: float = float(snap.get("revenue", 0.0))
	var daily_exp: float = float(snap.get("expenses", 0.0))
	var net: float = float(snap.get("net_profit", 0.0))
	_add_kv(pvb, "Gross Daily Revenue", FormatUtils.money(rev), UITheme.CYAN)
	_add_kv(pvb, "  • Building Maintenance", "-" + FormatUtils.money(float(snap.get("maintenance", 0.0))), UITheme.TEXT_DIM)
	_add_kv(pvb, "  • Production / Ingredients", "-" + FormatUtils.money(float(snap.get("resource_cost", 0.0))), UITheme.TEXT_DIM)
	_add_kv(pvb, "  • Employee Salaries", "-" + FormatUtils.money(float(snap.get("salaries", 0.0))), UITheme.TEXT_DIM)
	_add_kv(pvb, "  • Property Upkeep & Interest", "-" + FormatUtils.money(float(snap.get("property_tax", 0.0)) + float(snap.get("loan_interest", 0.0))), UITheme.TEXT_DIM)
	_add_kv(pvb, "Total Daily Expenses", "-" + FormatUtils.money(daily_exp), UITheme.ROSE)
	pvb.add_child(UITheme.make_divider())
	_add_kv(pvb, "NET DAILY PROFIT", FormatUtils.money_signed(net), UITheme.EMERALD if net >= 0.0 else UITheme.ROSE)
	_body.add_child(pl_card)

	# Custom 2D Daily History Chart
	var chart := FinanceChart.new()
	chart.set_history(GameState.daily_history)
	_body.add_child(chart)

	# City Economic Health & Supply Chain
	var sc_card := _make_card()
	var scvb := VBoxContainer.new()
	scvb.add_theme_constant_override("separation", 4)
	sc_card.add_child(scvb)
	scvb.add_child(UITheme.make_label("CITY MACRO INDICATORS", 13, UITheme.CYAN))
	_add_kv(scvb, "City Customer Population", FormatUtils.compact_int(int(cf.get("population", 450))), UITheme.EMERALD)
	_add_kv(scvb, "Customer Demand Index", FormatUtils.percent(float(cf.get("demand_mult", 1.0))), UITheme.CYAN)
	_add_kv(scvb, "Supply Chain Output / Need", "%.0f / %.0f (%s)" % [
		float(cf.get("supply_output", 0.0)), float(cf.get("supply_demand", 0.0)), FormatUtils.percent(float(cf.get("supply_ratio", 1.0)))
	], UITheme.AMBER if bool(cf.get("supply_bottleneck", false)) else UITheme.EMERALD)
	_add_kv(scvb, "Logistics Bonus", "+%d%%" % int(round(float(cf.get("logistics_bonus", 0.0)) * 100.0)), UITheme.GOLD)
	_add_kv(scvb, "Autonomous Efficiency Floor", FormatUtils.percent(float(cf.get("automation_floor", 0.28))), UITheme.PURPLE)
	_add_kv(scvb, "Financial Empire Synergy", "+%d%%" % int(round(float(cf.get("finance_synergy", 0.0)) * 100.0)), UITheme.GOLD)
	_body.add_child(sc_card)

	# Nexus Credit Bank (Loans & Debt)
	var bank_card := _make_card(UITheme.GOLD)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 5)
	bank_card.add_child(bvb)
	bvb.add_child(UITheme.make_label("NEXUS CREDIT BANK — CORPORATE LOANS", 13, UITheme.GOLD))
	_add_kv(bvb, "Current Debt Balance", FormatUtils.money(GameState.loan_balance), UITheme.ROSE if GameState.loan_balance > 0.0 else UITheme.EMERALD)
	_add_kv(bvb, "Credit Line Limit", FormatUtils.money(GameState.get_max_loan()), UITheme.CYAN)
	_add_kv(bvb, "Daily Interest Rate", "%.2f%% / day (%s/d)" % [
		GameState.get_daily_loan_interest_rate() * 100.0,
		FormatUtils.money(GameState.loan_balance * GameState.get_daily_loan_interest_rate())
	], UITheme.AMBER)

	var borrow_row: BoxContainer = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
	borrow_row.add_theme_constant_override("separation", 6)
	for amt in [10000.0, 50000.0, 250000.0]:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = "Borrow %s" % FormatUtils.money(amt)
		btn.disabled = (GameState.loan_balance + amt > GameState.get_max_loan())
		UITheme.style_button(btn, UITheme.GOLD, false, 11)
		var cap_amt: float = amt
		btn.pressed.connect(func(): GameState.take_loan(cap_amt))
		borrow_row.add_child(btn)
	bvb.add_child(borrow_row)

	var repay_row: BoxContainer = VBoxContainer.new() if _is_portrait_mode else HBoxContainer.new()
	repay_row.add_theme_constant_override("separation", 6)
	var r1 := Button.new()
	r1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.text = "Repay $10K"
	r1.disabled = (GameState.loan_balance <= 0.0 or not GameState.can_afford(minf(10000.0, GameState.loan_balance)))
	UITheme.style_button(r1, UITheme.EMERALD, false, 11)
	r1.pressed.connect(func(): GameState.repay_loan(10000.0))
	repay_row.add_child(r1)

	var r_all := Button.new()
	r_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_all.text = "Pay Off Full Debt (%s)" % FormatUtils.money(GameState.loan_balance)
	r_all.disabled = (GameState.loan_balance <= 0.0 or not GameState.can_afford(GameState.loan_balance))
	UITheme.style_button(r_all, UITheme.EMERALD, true, 11)
	r_all.pressed.connect(func(): GameState.repay_loan(GameState.loan_balance))
	repay_row.add_child(r_all)
	bvb.add_child(repay_row)
	_body.add_child(bank_card)


# ==============================================================================
# 6. RESEARCH TREE
# ==============================================================================
func _build_research_tab() -> void:
	var rp_day: float = float(GameState.last_economy_snapshot.get("rp_per_day", 2.5))
	var lab_speed: float = clampf(1.0 + maxf(0.0, rp_day - 2.5) / 48.0, 1.0, EconomyConfig.RESEARCH_MAX_SPEED_MULT)
	var hdr_card := _make_card(UITheme.PURPLE)
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 3)
	hdr_card.add_child(hvb)
	_add_kv(hvb, "Available Research Points", "%.0f RP  (+%.1f RP/day)" % [GameState.research_points, rp_day], UITheme.PURPLE)
	_add_kv(hvb, "Technologies Completed / Lab Speed", "%d / %d  •  %.2fx Speed" % [GameState.unlocked_research.size(), ProgressionManager.research_catalog.size(), lab_speed], UITheme.CYAN)
	_body.add_child(hdr_card)

	# Active In-Progress Simulation-Clock Project Banner
	if not GameState.active_research.is_empty():
		var ar: Dictionary = GameState.active_research
		var ar_item: Dictionary = ProgressionManager.get_research_item(str(ar.get("id", "")))
		var h_done: float = float(ar.get("hours_done", 0.0))
		var h_req: float = maxf(1.0, float(ar.get("hours_required", 12.0)))
		var pct: int = clampi(int(round((h_done / h_req) * 100.0)), 0, 100)
		var ar_card := _make_card(UITheme.GOLD)
		var avb := VBoxContainer.new()
		avb.add_theme_constant_override("separation", 5)
		ar_card.add_child(avb)
		var ahb := HBoxContainer.new()
		var al := UITheme.make_label("IN PROGRESS: %s (%d%%)" % [str(ar_item.get("name", ar["id"])), pct], 13, UITheme.GOLD)
		al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ahb.add_child(al)
		ahb.add_child(UITheme.make_badge("%.1f / %.0fh" % [h_done, h_req], UITheme.CYAN))
		avb.add_child(ahb)
		var apb := ProgressBar.new()
		apb.max_value = h_req
		apb.value = clampf(h_done, 0.0, h_req)
		UITheme.style_progress(apb, UITheme.GOLD)
		avb.add_child(apb)
		var cbtn := Button.new()
		cbtn.text = "Cancel Project (Refund 75% Cash + 100% RP)"
		UITheme.style_button(cbtn, UITheme.ROSE, false, 11)
		cbtn.pressed.connect(func(): ProgressionManager.cancel_active_research())
		avb.add_child(cbtn)
		_body.add_child(ar_card)

	var cats := HFlowContainer.new()
	cats.add_theme_constant_override("h_separation", 5)
	cats.add_theme_constant_override("v_separation", 5)
	var c_list: Array[String] = ["All"]
	c_list.append_array(ProgressionManager.RESEARCH_CATEGORIES)
	for c in c_list:
		var btn := Button.new()
		btn.text = c
		UITheme.style_button(btn, UITheme.PURPLE, _research_category == c, 11)
		var cap_c: String = c
		btn.pressed.connect(func():
			AudioManager.play("click")
			_research_category = cap_c
			_rebuild(false)
		)
		cats.add_child(btn)
	_body.add_child(cats)

	for item in ProgressionManager.research_catalog:
		if _research_category != "All" and str(item["category"]) != _research_category:
			continue
		var rid: String = str(item["id"])
		var rstate: String = ProgressionManager.get_research_state(rid)
		var check: Dictionary = ProgressionManager.can_start_research(rid)
		var border_col: Color = UITheme.EMERALD if rstate == "completed" else (UITheme.GOLD if rstate == "in_progress" else (UITheme.PURPLE if bool(check["ok"]) else UITheme.BORDER_SUBTLE))
		var card := _make_card(border_col)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 6)
		top.add_theme_constant_override("v_separation", 4)
		var nl := UITheme.make_label(str(item["name"]), 14, UITheme.EMERALD if rstate == "completed" else (UITheme.GOLD if rstate == "in_progress" else UITheme.TEXT_MAIN))
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nl)
		top.add_child(UITheme.make_badge(str(item["category"]), UITheme.PURPLE))
		top.add_child(UITheme.make_badge("%dh" % int(item.get("duration_hours", 12)), UITheme.TEXT_DIM))
		vb.add_child(top)

		var el := UITheme.make_label(str(item["effect_text"]), 12, UITheme.CYAN if rstate == "completed" else UITheme.TEXT_MAIN)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(el)

		var prereqs: Array = item["prereqs"]
		if not prereqs.is_empty():
			var pnames: PackedStringArray = []
			for pr in prereqs:
				var p_ok: bool = GameState.has_research(str(pr))
				pnames.append(("[OK] " if p_ok else "[Locked] ") + str(ProgressionManager.get_research_item(str(pr)).get("name", pr)))
			vb.add_child(UITheme.make_label("Prerequisites: " + ", ".join(pnames), 11, UITheme.TEXT_DIM))

		if rstate == "completed":
			vb.add_child(UITheme.make_badge("COMPLETED & ACTIVE", UITheme.EMERALD))
		elif rstate == "in_progress":
			vb.add_child(UITheme.make_badge("RESEARCH IN PROGRESS...", UITheme.GOLD))
		else:
			var cost_cash: float = float(item["cost_cash"])
			var needs_confirm: bool = (cost_cash >= EconomyConfig.RESEARCH_CONFIRM_CASH_THRESHOLD)
			var btn := Button.new()
			if needs_confirm and _confirm_research_id == rid and bool(check["ok"]):
				btn.text = "CONFIRM START: %s + %d RP (%dh)" % [FormatUtils.money(cost_cash), int(item["cost_rp"]), int(item.get("duration_hours", 12))]
				UITheme.style_button(btn, UITheme.EMERALD, true, 12)
				var cap_rid_c: String = rid
				btn.pressed.connect(func():
					_confirm_research_id = ""
					ProgressionManager.start_research(cap_rid_c)
				)
			else:
				btn.text = "Start Research (%s + %d RP • %dh)" % [FormatUtils.money(cost_cash), int(item["cost_rp"]), int(item.get("duration_hours", 12))]
				btn.disabled = not bool(check["ok"])
				if not bool(check["ok"]):
					btn.tooltip_text = str(check["reason"])
				UITheme.style_button(btn, UITheme.PURPLE, true, 12)
				var cap_rid: String = rid
				btn.pressed.connect(func():
					if needs_confirm:
						_confirm_research_id = cap_rid
						AudioManager.play("click")
						_rebuild(true)
					else:
						ProgressionManager.start_research(cap_rid)
				)
			vb.add_child(btn)
			if not bool(check["ok"]) and not str(check.get("reason", "")).is_empty():
				var why_l := UITheme.make_label(str(check["reason"]), 10, UITheme.AMBER)
				why_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb.add_child(why_l)
		_body.add_child(card)


# ==============================================================================
# 7. OBJECTIVES & ACHIEVEMENTS
# ==============================================================================
func _build_objectives_tab() -> void:
	_body.add_child(UITheme.make_label("EMPIRE OBJECTIVES", 13, UITheme.CYAN))
	# Sort so Claimable come first, then In-Progress, then Claimed at bottom!
	var sorted_objs: Array[Dictionary] = []
	for obj in ProgressionManager.objectives_catalog:
		var oid: String = str(obj["id"])
		if GameState.completed_objectives.has(oid) and not GameState.claimed_objectives.has(oid):
			sorted_objs.append(obj)
	for obj in ProgressionManager.objectives_catalog:
		var oid: String = str(obj["id"])
		if not GameState.completed_objectives.has(oid):
			sorted_objs.append(obj)
	for obj in ProgressionManager.objectives_catalog:
		var oid: String = str(obj["id"])
		if GameState.claimed_objectives.has(oid):
			sorted_objs.append(obj)

	var currency_types: Array[String] = ["cash", "daily_profit", "lifetime_revenue"]
	for obj in sorted_objs:
		var oid: String = str(obj["id"])
		var completed: bool = GameState.completed_objectives.has(oid)
		var claimed: bool = GameState.claimed_objectives.has(oid)
		var otype: String = str(obj["type"])
		var cur: float = ProgressionManager.get_metric_value(otype)
		var tgt: float = float(obj["target"])

		var border: Color = UITheme.GOLD if (completed and not claimed) else (UITheme.EMERALD if claimed else UITheme.BORDER_SUBTLE)
		var card := _make_card(border)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 6)
		top.add_theme_constant_override("v_separation", 4)
		var tl := UITheme.make_label(str(obj["title"]), 13, UITheme.GOLD if completed else UITheme.TEXT_MAIN)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(tl)
		top.add_child(UITheme.make_badge("%s + %d RP" % [FormatUtils.money(float(obj["reward_cash"])), int(obj["reward_rp"])], UITheme.GOLD))
		vb.add_child(top)

		vb.add_child(UITheme.make_label(str(obj["desc"]), 11, UITheme.TEXT_DIM))

		var pb := ProgressBar.new()
		pb.max_value = maxf(1.0, tgt)
		pb.value = clampf(cur, 0.0, tgt)
		UITheme.style_progress(pb, UITheme.EMERALD if completed else UITheme.CYAN)
		vb.add_child(pb)

		if claimed:
			vb.add_child(UITheme.make_badge("COMPLETED & CLAIMED", UITheme.EMERALD))
		elif completed:
			var cbtn := Button.new()
			cbtn.text = "Claim Reward (%s + %d RP)" % [FormatUtils.money(float(obj["reward_cash"])), int(obj["reward_rp"])]
			UITheme.style_button(cbtn, UITheme.GOLD, true, 12)
			var cap_oid: String = oid
			cbtn.pressed.connect(func(): ProgressionManager.claim_objective(cap_oid))
			vb.add_child(cbtn)
		else:
			var prog_txt: String = "Progress: %s / %s" % [FormatUtils.money(minf(cur, tgt)), FormatUtils.money(tgt)] if currency_types.has(otype) else "Progress: %.0f / %.0f" % [minf(cur, tgt), tgt]
			vb.add_child(UITheme.make_label(prog_txt, 11, UITheme.TEXT_DIM))
		_body.add_child(card)

	_body.add_child(UITheme.make_divider())
	_body.add_child(UITheme.make_label("ACHIEVEMENTS (%d / %d)" % [GameState.unlocked_achievements.size(), ProgressionManager.achievements_catalog.size()], 13, UITheme.GOLD))
	for ach in ProgressionManager.achievements_catalog:
		var aid: String = str(ach["id"])
		var got: bool = GameState.unlocked_achievements.has(aid)
		var acard := _make_card(UITheme.GOLD if got else UITheme.BORDER_SUBTLE)
		var ahb := HBoxContainer.new()
		acard.add_child(ahb)
		var avb := VBoxContainer.new()
		avb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		avb.add_child(UITheme.make_label(str(ach["title"]), 13, UITheme.GOLD if got else UITheme.TEXT_DIM))
		avb.add_child(UITheme.make_label(str(ach["desc"]), 11, UITheme.TEXT_MAIN if got else UITheme.TEXT_DIM))
		ahb.add_child(avb)
		ahb.add_child(UITheme.make_badge("UNLOCKED" if got else "LOCKED", UITheme.GOLD if got else UITheme.TEXT_DIM))
		_body.add_child(acard)


# ==============================================================================
# 8. STATISTICS
# ==============================================================================
func _build_statistics_tab() -> void:
	var card := _make_card(UITheme.CYAN)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)
	vb.add_child(UITheme.make_label("LIFETIME CORPORATE LEDGER", 14, UITheme.CYAN))
	_add_kv(vb, "Current Day", "Day %d (%s)" % [GameState.day, FormatUtils.format_hour(GameState.hour)], UITheme.TEXT_MAIN)
	_add_kv(vb, "Available Cash", FormatUtils.money(GameState.cash), UITheme.GOLD)
	_add_kv(vb, "Business & Land Assets", FormatUtils.money(GameState.get_business_assets_value()), UITheme.CYAN)
	_add_kv(vb, "Outstanding Loans", FormatUtils.money(GameState.loan_balance), UITheme.ROSE)
	_add_kv(vb, "Total Empire Valuation", FormatUtils.money(GameState.get_total_valuation()), UITheme.GOLD)
	vb.add_child(UITheme.make_divider())
	_add_kv(vb, "Lifetime Revenue Earned", FormatUtils.money(GameState.lifetime_revenue), UITheme.EMERALD)
	_add_kv(vb, "Lifetime Operating Expenses", FormatUtils.money(GameState.lifetime_expenses), UITheme.ROSE)
	_add_kv(vb, "Lifetime Operating Surplus", FormatUtils.money_signed(GameState.lifetime_revenue - GameState.lifetime_expenses), UITheme.CYAN)
	_add_kv(vb, "Peak Single-Day Profit", FormatUtils.money_signed(GameState.peak_daily_profit), UITheme.EMERALD)
	vb.add_child(UITheme.make_divider())
	_add_kv(vb, "Active Businesses", str(GameState.buildings.size()), UITheme.TEXT_MAIN)
	_add_kv(vb, "Total Constructed", str(GameState.total_buildings_constructed), UITheme.TEXT_MAIN)
	_add_kv(vb, "Upgrades Completed", str(GameState.total_upgrades_performed), UITheme.TEXT_MAIN)
	_add_kv(vb, "Employees Trained", str(GameState.total_employees_trained), UITheme.TEXT_MAIN)
	_add_kv(vb, "Technologies Researched", "%d / %d" % [GameState.unlocked_research.size(), ProgressionManager.research_catalog.size()], UITheme.PURPLE)
	_add_kv(vb, "Achievements Earned", "%d / %d" % [GameState.unlocked_achievements.size(), ProgressionManager.achievements_catalog.size()], UITheme.GOLD)
	_body.add_child(card)

	# Revenue by Sector
	var sec_card := _make_card()
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 4)
	sec_card.add_child(svb)
	svb.add_child(UITheme.make_label("DAILY REVENUE BY SECTOR", 13, UITheme.CYAN))
	var rev_map: Dictionary = GameState.last_economy_snapshot.get("rev_by_category", {})
	var max_sec: float = 1.0
	for cat in BusinessCatalog.CATEGORIES:
		max_sec = maxf(max_sec, float(rev_map.get(cat, 0.0)))
	for cat in BusinessCatalog.CATEGORIES:
		var val: float = float(rev_map.get(cat, 0.0))
		_add_kv(svb, cat, FormatUtils.money(val) + "/day", BusinessCatalog.CATEGORY_COLORS.get(cat, UITheme.CYAN))
		var pb := ProgressBar.new()
		pb.max_value = max_sec
		pb.value = val
		UITheme.style_progress(pb, BusinessCatalog.CATEGORY_COLORS.get(cat, UITheme.CYAN))
		svb.add_child(pb)
	_body.add_child(sec_card)

	# Progression Milestone History Log
	var hist_card := _make_card()
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 3)
	hist_card.add_child(hvb)
	hvb.add_child(UITheme.make_label("EMPIRE MILESTONE HISTORY", 13, UITheme.GOLD))
	if GameState.progression_history.is_empty():
		hvb.add_child(UITheme.make_label("Unlock districts, research technologies, acquire rivals, and reach stages to build your corporate legacy.", 11, UITheme.TEXT_DIM))
	else:
		var start_h: int = maxi(0, GameState.progression_history.size() - 8)
		for hi in range(GameState.progression_history.size() - 1, start_h - 1, -1):
			var ph: Dictionary = GameState.progression_history[hi]
			var hl := UITheme.make_label("Day %d • %s — %s" % [int(ph.get("day", 1)), str(ph.get("title", "")), str(ph.get("detail", ""))], 11, UITheme.TEXT_MAIN)
			hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hvb.add_child(hl)
	_body.add_child(hist_card)


# ==============================================================================
# 9. SETTINGS & SAVE MANAGEMENT
# ==============================================================================
func _build_settings_tab() -> void:
	# Save / Load Card
	var save_card := _make_card(UITheme.EMERALD)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 6)
	save_card.add_child(svb)
	svb.add_child(UITheme.make_label("SAVE & LOAD EMPIRE", 13, UITheme.EMERALD))

	var meta: Dictionary = SaveManager.get_save_metadata(SaveManager.MANUAL_SAVE_PATH)
	if not meta.is_empty():
		svb.add_child(UITheme.make_label("Last Manual Save: Day %d  •  %s  •  %d Businesses (%s)" % [
			int(meta["day"]), FormatUtils.money(float(meta["cash"])), int(meta["buildings_count"]), str(meta["saved_at"])
		], 11, UITheme.TEXT_DIM))
	else:
		svb.add_child(UITheme.make_label("No manual save file recorded yet.", 11, UITheme.TEXT_DIM))

	var shb := HBoxContainer.new()
	shb.add_theme_constant_override("separation", 8)
	var save_btn := Button.new()
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.text = "Save Game Now"
	UITheme.style_button(save_btn, UITheme.EMERALD, true, 12)
	save_btn.pressed.connect(func():
		SaveManager.save_game()
		_refresh_now()
	)
	shb.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_btn.text = "Load Latest Save"
	load_btn.disabled = not SaveManager.has_any_save()
	UITheme.style_button(load_btn, UITheme.CYAN, false, 12)
	load_btn.pressed.connect(func(): SaveManager.load_game())
	shb.add_child(load_btn)
	svb.add_child(shb)
	_body.add_child(save_card)

	# Preferences Card
	var pref_card := _make_card()
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 8)
	pref_card.add_child(pvb)
	pvb.add_child(UITheme.make_label("PREFERENCES", 13, UITheme.CYAN))

	var auto_chk := CheckButton.new()
	auto_chk.text = "Autosave every 5 game days"
	auto_chk.button_pressed = AudioManager.autosave_enabled
	auto_chk.toggled.connect(func(v: bool):
		AudioManager.autosave_enabled = v
		AudioManager.save_settings()
	)
	pvb.add_child(auto_chk)

	var dn_chk := CheckButton.new()
	dn_chk.text = "Dynamic Day / Dusk / Night Lighting Cycle"
	dn_chk.button_pressed = AudioManager.day_night_enabled
	dn_chk.toggled.connect(func(v: bool):
		AudioManager.day_night_enabled = v
		AudioManager.save_settings()
	)
	pvb.add_child(dn_chk)

	var vfx_chk := CheckButton.new()
	vfx_chk.text = "Visual Effects (Build Bursts, Steam, Drones & Cash Popups)"
	vfx_chk.button_pressed = AudioManager.vfx_enabled
	vfx_chk.toggled.connect(func(v: bool):
		AudioManager.vfx_enabled = v
		AudioManager.save_settings()
	)
	pvb.add_child(vfx_chk)

	# Graphics & Environmental Population Quality Preset Selector
	var profile_tag: String = "Mobile Profile" if (PlatformManager != null and PlatformManager.is_mobile()) else "Desktop Profile"
	pvb.add_child(UITheme.make_label("Graphics & Living City Quality (%s)" % profile_tag, 12, UITheme.CYAN))
	var dens_hb := HBoxContainer.new()
	dens_hb.add_theme_constant_override("separation", 6)
	var dens_labels: Array[String] = ["Low", "Medium", "High"]
	for di in range(3):
		var dbtn := Button.new()
		dbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dbtn.text = dens_labels[di]
		UITheme.style_button(dbtn, UITheme.CYAN, AudioManager.env_density == di, 12)
		var cap_di: int = di
		dbtn.pressed.connect(func():
			AudioManager.env_density = cap_di
			AudioManager.play("click")
			AudioManager.save_settings()
			_refresh_now()
		)
		dens_hb.add_child(dbtn)
	pvb.add_child(dens_hb)

	pvb.add_child(UITheme.make_divider())
	pvb.add_child(UITheme.make_label("AUDIO MIXER", 12, UITheme.CYAN))

	var mv_lbl := UITheme.make_label("Master Volume: %d%%" % int(round(AudioManager.master_volume * 100.0)), 12, UITheme.TEXT_DIM)
	pvb.add_child(mv_lbl)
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
	pvb.add_child(mv)

	var mus_lbl := UITheme.make_label("Music Volume: %d%%" % int(round(AudioManager.music_volume * 100.0)), 12, UITheme.TEXT_DIM)
	pvb.add_child(mus_lbl)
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
	pvb.add_child(mus)

	var sfx_lbl := UITheme.make_label("Sound Effects Volume: %d%%" % int(round(AudioManager.sfx_volume * 100.0)), 12, UITheme.TEXT_DIM)
	pvb.add_child(sfx_lbl)
	var sv := HSlider.new()
	sv.min_value = 0.0
	sv.max_value = 1.0
	sv.step = 0.05
	sv.value = AudioManager.sfx_volume
	sv.value_changed.connect(func(v: float):
		AudioManager.sfx_volume = v
		sfx_lbl.text = "Sound Effects Volume: %d%%" % int(round(v * 100.0))
		AudioManager.save_settings()
	)
	pvb.add_child(sv)

	var amb_lbl := UITheme.make_label("City Ambience Volume: %d%%" % int(round(AudioManager.ambient_volume * 100.0)), 12, UITheme.TEXT_DIM)
	pvb.add_child(amb_lbl)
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
	pvb.add_child(av)

	var cs_lbl := UITheme.make_label("Camera Speed / Sensitivity: %.1fx" % AudioManager.camera_sensitivity, 12, UITheme.TEXT_DIM)
	pvb.add_child(cs_lbl)
	var cs := HSlider.new()
	cs.min_value = 0.5
	cs.max_value = 2.0
	cs.step = 0.1
	cs.value = AudioManager.camera_sensitivity
	cs.value_changed.connect(func(v: float):
		AudioManager.camera_sensitivity = v
		cs_lbl.text = "Camera Speed / Sensitivity: %.1fx" % v
		AudioManager.save_settings()
	)
	pvb.add_child(cs)
	_body.add_child(pref_card)

	# Controls Reference Card (Adaptive for Touchscreen & Desktop)
	var ctrl_card := _make_card()
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 3)
	ctrl_card.add_child(cvb)
	if _is_touch_mode:
		cvb.add_child(UITheme.make_label("TOUCHSCREEN CONTROLS", 13, UITheme.CYAN))
		_add_kv(cvb, "Pan City Camera", "1-Finger Drag")
		_add_kv(cvb, "Zoom / Orbit", "2-Finger Pinch / Twist")
		_add_kv(cvb, "Select Plot / Building", "Single Tap")
		_add_kv(cvb, "Construct Building", "Tap Plot -> Tap Confirm")
		_add_kv(cvb, "Close Panel / Cancel", "Close or Android Back")
		cvb.add_child(UITheme.make_divider())
	cvb.add_child(UITheme.make_label("PC KEYBOARD & MOUSE CONTROLS", 13, UITheme.CYAN))
	_add_kv(cvb, "Pan Camera", "W A S D / Arrows / Right-Drag")
	_add_kv(cvb, "Rotate / Reset View", "Q / E  •  R")
	_add_kv(cvb, "Zoom In / Out", "Mouse Wheel")
	_add_kv(cvb, "Pause / Speed 1x-4x", "Space / 1 / 2 / 3")
	_add_kv(cvb, "Cancel Build / Close", "Right-Click / Esc")
	_body.add_child(ctrl_card)

	# Main Menu Button
	var menu_btn := Button.new()
	menu_btn.text = "Save & Return to Main Menu"
	UITheme.style_button(menu_btn, UITheme.AMBER, true, 13)
	menu_btn.pressed.connect(func():
		SaveManager.save_autosave()
		AudioManager.play("click")
		return_to_menu_requested.emit()
	)
	_body.add_child(menu_btn)
