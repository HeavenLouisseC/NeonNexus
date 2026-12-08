class_name UITheme
extends RefCounted

## Cohesive modern dark cyber-finance UI theme helpers for NEON NEXUS.

const BG_DEEP := Color(0.04, 0.06, 0.11, 0.94)
const BG_PANEL := Color(0.06, 0.09, 0.16, 0.94)
const BG_CARD := Color(0.09, 0.13, 0.22, 0.96)
const BG_CARD_HOVER := Color(0.12, 0.18, 0.30, 0.98)
const BORDER_SUBTLE := Color(0.20, 0.30, 0.46, 0.65)
const BORDER_GLOW := Color(0.0, 0.86, 0.98, 0.78)

const CYAN := Color(0.0, 0.90, 1.0)
const EMERALD := Color(0.14, 0.92, 0.58)
const ROSE := Color(1.0, 0.34, 0.44)
const GOLD := Color(1.0, 0.82, 0.24)
const AMBER := Color(1.0, 0.62, 0.22)
const PURPLE := Color(0.86, 0.38, 0.98)
const TEXT_MAIN := Color(0.94, 0.97, 1.0)
const TEXT_DIM := Color(0.62, 0.72, 0.85)


static func make_stylebox(bg: Color, border: Color = BORDER_SUBTLE, radius: int = 8, border_w: int = 1, pad_h: int = 10, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_panel(panel: PanelContainer, bg: Color = BG_PANEL, border: Color = BORDER_SUBTLE, radius: int = 10, pad_h: int = 12, pad_v: int = 10) -> void:
	panel.add_theme_stylebox_override("panel", make_stylebox(bg, border, radius, 1, pad_h, pad_v))


static func style_button(btn: Button, accent: Color = CYAN, solid: bool = false, font_sz: int = 13) -> void:
	var norm_bg: Color = Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.28, 0.95) if solid else Color(0.09, 0.14, 0.23, 0.94)
	var hov_bg: Color = Color(accent.r * 0.42, accent.g * 0.42, accent.b * 0.42, 0.98) if solid else Color(0.14, 0.22, 0.35, 0.98)
	var prs_bg: Color = Color(accent.r * 0.52, accent.g * 0.52, accent.b * 0.52, 1.0)
	var dis_bg: Color = Color(0.07, 0.09, 0.14, 0.75)

	btn.add_theme_stylebox_override("normal", make_stylebox(norm_bg, accent.darkened(0.25) if solid else BORDER_SUBTLE, 7, 1, 10, 6))
	btn.add_theme_stylebox_override("hover", make_stylebox(hov_bg, accent, 7, 1, 10, 6))
	btn.add_theme_stylebox_override("pressed", make_stylebox(prs_bg, accent, 7, 1, 10, 6))
	btn.add_theme_stylebox_override("disabled", make_stylebox(dis_bg, Color(0.16, 0.20, 0.28, 0.5), 7, 1, 10, 6))
	btn.add_theme_stylebox_override("focus", make_stylebox(hov_bg, accent, 7, 1, 10, 6))

	btn.add_theme_color_override("font_color", TEXT_MAIN)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.50, 0.60))
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_progress(pb: ProgressBar, fill_col: Color = CYAN) -> void:
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 10)
	pb.add_theme_stylebox_override("background", make_stylebox(Color(0.05, 0.08, 0.14, 0.95), Color(0.16, 0.24, 0.36, 0.6), 5, 1, 0, 0))
	pb.add_theme_stylebox_override("fill", make_stylebox(fill_col, fill_col, 5, 0, 0, 0))


static func make_label(text: String, font_sz: int = 13, color: Color = TEXT_MAIN, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", color)
	return lbl


static func make_badge(text: String, col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_stylebox(Color(col.r * 0.2, col.g * 0.2, col.b * 0.2, 0.92), col, 5, 1, 7, 2))
	var lbl := make_label(text, 11, col.lightened(0.25))
	pc.add_child(lbl)
	return pc


static func make_divider() -> ColorRect:
	var cr := ColorRect.new()
	cr.color = Color(0.20, 0.30, 0.45, 0.45)
	cr.custom_minimum_size = Vector2(0, 1)
	cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return cr


static func apply_touch_targets_recursive(node: Node, min_button_h: float = 44.0, wrap_long_buttons: bool = false) -> void:
	if node is Button:
		var btn: Button = node
		btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, min_button_h)
		if wrap_long_buttons and btn.text.length() > 22:
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif node is HSlider:
		var sl: HSlider = node
		sl.custom_minimum_size.y = maxf(sl.custom_minimum_size.y, 34.0)
	for child in node.get_children():
		apply_touch_targets_recursive(child, min_button_h, wrap_long_buttons)
