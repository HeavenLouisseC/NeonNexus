class_name ToastManager
extends VBoxContainer

## Non-intrusive animated toast notification stack for economic and progression alerts.

const MAX_TOASTS: int = 4


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	GameState.notification_pushed.connect(push_toast)


func push_toast(title: String, body: String, kind: String = "info") -> void:
	while get_child_count() >= MAX_TOASTS:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()

	var accent: Color = UITheme.CYAN
	match kind:
		"success":
			accent = UITheme.EMERALD
		"warning":
			accent = UITheme.AMBER
		"achievement":
			accent = UITheme.GOLD

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UITheme.make_stylebox(Color(0.06, 0.09, 0.16, 0.94), accent, 8, 2, 12, 9))

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)

	var t_lbl := UITheme.make_label(title, 13, accent.lightened(0.15))
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t_lbl)

	var b_lbl := UITheme.make_label(body, 11, UITheme.TEXT_MAIN)
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(b_lbl)

	add_child(card)
	card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	tw.tween_interval(4.2 if kind != "achievement" else 5.5)
	tw.tween_property(card, "modulate:a", 0.0, 0.35)
	tw.tween_callback(card.queue_free)
