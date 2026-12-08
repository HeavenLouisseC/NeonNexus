class_name FinanceChart
extends Control

## Custom-drawn 2D financial chart visualizing real daily Revenue, Expenses, and Net Profit.

var history: Array[Dictionary] = []


func _ready() -> void:
	custom_minimum_size = Vector2(360, 175)


func set_history(data: Array[Dictionary]) -> void:
	history = data.duplicate()
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.05, 0.08, 0.14, 0.95), true)
	draw_rect(rect, Color(0.18, 0.28, 0.44, 0.7), false, 1.0)

	var font: Font = ThemeDB.fallback_font
	var pad_l: float = 58.0
	var pad_r: float = 14.0
	var pad_t: float = 24.0
	var pad_b: float = 24.0
	var chart_w: float = maxf(20.0, size.x - pad_l - pad_r)
	var chart_h: float = maxf(20.0, size.y - pad_t - pad_b)

	# Legend header
	draw_string(font, Vector2(pad_l, 15.0), "Revenue", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.CYAN)
	draw_string(font, Vector2(pad_l + 68.0, 15.0), "Expenses", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.ROSE)
	draw_string(font, Vector2(pad_l + 140.0, 15.0), "Net Profit", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.EMERALD)

	if history.is_empty():
		draw_string(font, Vector2(pad_l + 20.0, pad_t + chart_h * 0.5), "Complete Day 1 to chart daily financial trends...", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.TEXT_DIM)
		return

	var min_val: float = 0.0
	var max_val: float = 1000.0
	for entry in history:
		max_val = maxf(max_val, float(entry.get("revenue", 0.0)))
		max_val = maxf(max_val, float(entry.get("expenses", 0.0)))
		min_val = minf(min_val, float(entry.get("profit", 0.0)))
	max_val *= 1.15
	if min_val < 0.0:
		min_val *= 1.15
	var val_span: float = maxf(1.0, max_val - min_val)

	# Horizontal gridlines & axis labels
	for i in range(4):
		var frac: float = float(i) / 3.0
		var y: float = pad_t + chart_h * frac
		var v: float = lerpf(max_val, min_val, frac)
		draw_line(Vector2(pad_l, y), Vector2(pad_l + chart_w, y), Color(0.18, 0.26, 0.38, 0.55), 1.0)
		draw_string(font, Vector2(4.0, y + 4.0), FormatUtils.money(v), HORIZONTAL_ALIGNMENT_LEFT, pad_l - 8.0, 10, UITheme.TEXT_DIM)

	var zero_y: float = pad_t + ((max_val - 0.0) / val_span) * chart_h
	draw_line(Vector2(pad_l, zero_y), Vector2(pad_l + chart_w, zero_y), Color(0.45, 0.58, 0.72, 0.65), 1.2)

	var n: int = history.size()
	var rev_pts := PackedVector2Array()
	var exp_pts := PackedVector2Array()
	var prof_pts := PackedVector2Array()

	for i in range(n):
		var entry: Dictionary = history[i]
		var x: float = pad_l + (chart_w * 0.5 if n == 1 else (float(i) / float(n - 1)) * chart_w)
		var ry: float = pad_t + ((max_val - float(entry.get("revenue", 0.0))) / val_span) * chart_h
		var ey: float = pad_t + ((max_val - float(entry.get("expenses", 0.0))) / val_span) * chart_h
		var py: float = pad_t + ((max_val - float(entry.get("profit", 0.0))) / val_span) * chart_h
		rev_pts.append(Vector2(x, ry))
		exp_pts.append(Vector2(x, ey))
		prof_pts.append(Vector2(x, py))

	if n >= 2:
		draw_polyline(rev_pts, UITheme.CYAN, 2.2, true)
		draw_polyline(exp_pts, UITheme.ROSE, 1.8, true)
		draw_polyline(prof_pts, UITheme.EMERALD, 2.6, true)

	for i in range(n):
		draw_circle(rev_pts[i], 3.0, UITheme.CYAN)
		draw_circle(exp_pts[i], 2.5, UITheme.ROSE)
		draw_circle(prof_pts[i], 3.4, UITheme.EMERALD)

	# First and last day labels
	var first_day: int = int(history[0].get("day", 1))
	var last_day: int = int(history[n - 1].get("day", 1))
	draw_string(font, Vector2(pad_l, size.y - 6.0), "Day %d" % first_day, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.TEXT_DIM)
	if n > 1:
		draw_string(font, Vector2(pad_l + chart_w - 42.0, size.y - 6.0), "Day %d" % last_day, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.TEXT_DIM)
