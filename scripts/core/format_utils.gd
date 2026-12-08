class_name FormatUtils
extends RefCounted

## Utility formatting helpers for currency, percentages, numbers, and in-game time.

static func money(amount: float) -> String:
	var neg: bool = amount < 0.0
	var abs_val: float = absf(amount)
	var prefix: String = "-$" if neg else "$"
	if abs_val >= 1_000_000_000.0:
		return "%s%.2fB" % [prefix, abs_val / 1_000_000_000.0]
	if abs_val >= 1_000_000.0:
		return "%s%.2fM" % [prefix, abs_val / 1_000_000.0]
	if abs_val >= 100_000.0:
		return "%s%.1fK" % [prefix, abs_val / 1_000.0]
	return prefix + _add_commas(int(round(abs_val)))


static func money_signed(amount: float) -> String:
	if amount > 0.05:
		return "+" + money(amount)
	if amount < -0.05:
		return money(amount)
	return "$0"


static func _add_commas(value: int) -> String:
	var s: String = str(abs(value))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out


static func percent(ratio: float) -> String:
	return "%d%%" % int(round(ratio * 100.0))


static func format_hour(hour: float) -> String:
	var h: int = int(floor(hour)) % 24
	var m: int = int(floor((hour - floor(hour)) * 60.0))
	return "%02d:%02d" % [h, m]


static func compact_int(value: int) -> String:
	if value >= 1_000_000:
		return "%.2fM" % (float(value) / 1_000_000.0)
	if value >= 10_000:
		return "%.1fK" % (float(value) / 1_000.0)
	return _add_commas(value)
