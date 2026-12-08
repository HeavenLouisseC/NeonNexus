extends Node

## Centralized cross-platform capability, orientation, safe-area, and OS lifecycle service.
## Keeps platform checks out of gameplay simulation, economy, progression, and save code.

signal orientation_changed(is_portrait: bool, viewport_size: Vector2)
signal platform_profile_changed()
signal app_lifecycle_paused()
signal app_lifecycle_resumed()
signal app_focus_lost()
signal app_focus_gained()
signal back_requested()

enum PlatformOverride {
	AUTO = 0,
	DESKTOP_WINDOWS = 1,
	MOBILE_ANDROID = 2,
}

var platform_override: int = PlatformOverride.AUTO
## -1 = auto, 0 = force no touch, 1 = force touch
var touch_override: int = -1
## Optional override for testing safe-area cutouts (left, top, right, bottom in logical px)
var simulated_safe_insets: Dictionary = {}

var _last_viewport_size: Vector2 = Vector2(1600.0, 900.0)
var _last_is_portrait: bool = false
var _is_app_paused: bool = false
var _has_received_touch: bool = false
var _updating_scale: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	_apply_dynamic_content_scale()
	_last_viewport_size = get_viewport_size()
	_last_is_portrait = is_portrait()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not _has_received_touch:
		_has_received_touch = true
		platform_profile_changed.emit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_trigger_lifecycle_pause()
		NOTIFICATION_APPLICATION_RESUMED:
			_trigger_lifecycle_resume()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			app_focus_lost.emit()
			if is_mobile() and not _is_app_paused:
				_trigger_lifecycle_pause()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			app_focus_gained.emit()
			if is_mobile() and _is_app_paused:
				_trigger_lifecycle_resume()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_requested.emit()


func _trigger_lifecycle_pause() -> void:
	if _is_app_paused:
		return
	_is_app_paused = true
	app_lifecycle_paused.emit()


func _trigger_lifecycle_resume() -> void:
	if not _is_app_paused:
		return
	_is_app_paused = false
	app_lifecycle_resumed.emit()


func _on_viewport_size_changed() -> void:
	if _updating_scale:
		return
	_apply_dynamic_content_scale()
	notify_viewport_changed(false)


func _get_physical_window_size() -> Vector2i:
	var win := get_window()
	if win != null and win.size.x > 0 and win.size.y > 0:
		return win.size
	return Vector2i(1600, 900)


func _apply_dynamic_content_scale() -> void:
	var win := get_window()
	if win == null:
		return
	var phys := _get_physical_window_size()
	var phys_portrait: bool = phys.y > phys.x
	var target_scale_size: Vector2i
	if phys_portrait:
		# Mobile Portrait: 480 logical px width keeps 44-48px touch targets & crisp 12-16px typography
		# at both 720x1280 (~480x854) and 1080x2400 (~480x1067).
		target_scale_size = Vector2i(480, 854)
	elif is_mobile() or (phys.x <= 1280 and phys.y <= 760) or (float(phys.x) / maxf(1.0, float(phys.y)) >= 2.0):
		# Mobile / Compact / Ultrawide Phone Landscape (1280x720 -> 1280x720; 2400x1080 -> 1600x720)
		target_scale_size = Vector2i(1280, 720)
	else:
		# Standard Desktop PC Landscape (1600x900, 1920x1080, 2560x1440)
		target_scale_size = Vector2i(1600, 900)

	if win.content_scale_size != target_scale_size:
		_updating_scale = true
		win.content_scale_size = target_scale_size
		_updating_scale = false


func notify_viewport_changed(force: bool = false) -> void:
	var vp_size := get_viewport_size()
	var now_portrait := is_portrait()
	if force or vp_size.distance_squared_to(_last_viewport_size) > 0.25 or now_portrait != _last_is_portrait:
		_last_viewport_size = vp_size
		_last_is_portrait = now_portrait
		orientation_changed.emit(now_portrait, vp_size)


func is_android() -> bool:
	if platform_override == PlatformOverride.MOBILE_ANDROID:
		return true
	if platform_override == PlatformOverride.DESKTOP_WINDOWS:
		return false
	return OS.has_feature("android")


func is_ios() -> bool:
	if platform_override != PlatformOverride.AUTO:
		return false
	return OS.has_feature("ios")


func is_windows() -> bool:
	if platform_override == PlatformOverride.DESKTOP_WINDOWS:
		return true
	if platform_override == PlatformOverride.MOBILE_ANDROID:
		return false
	return OS.has_feature("windows")


func is_mobile() -> bool:
	if platform_override == PlatformOverride.MOBILE_ANDROID:
		return true
	if platform_override == PlatformOverride.DESKTOP_WINDOWS:
		return false
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")


func has_touchscreen() -> bool:
	if touch_override == 1:
		return true
	if touch_override == 0:
		return false
	return is_mobile() or DisplayServer.is_touchscreen_available() or _has_received_touch


func has_mouse_keyboard() -> bool:
	if is_mobile():
		return false
	return true


func is_touch_ui_mode() -> bool:
	return is_mobile() or has_touchscreen() or is_portrait()


func get_viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var rect := vp.get_visible_rect()
		if rect.size.x > 1.0 and rect.size.y > 1.0:
			return rect.size
	return Vector2(1600.0, 900.0)


func is_portrait() -> bool:
	var win := get_window()
	if win != null and win.size.x > 0 and win.size.y > 0:
		return win.size.y > win.size.x
	var s := get_viewport_size()
	return s.y > s.x


func is_landscape() -> bool:
	return not is_portrait()


func get_ui_scale_tier() -> String:
	var s := get_viewport_size()
	if s.y > s.x:
		return "portrait"
	if is_mobile() or s.x < 1180.0 or s.y < 680.0:
		return "compact_landscape"
	return "desktop_landscape"


func get_min_touch_target() -> float:
	if is_touch_ui_mode():
		return 46.0
	return 32.0


func get_safe_insets() -> Dictionary:
	if not simulated_safe_insets.is_empty():
		return {
			"left": maxf(0.0, float(simulated_safe_insets.get("left", 0.0))),
			"top": maxf(0.0, float(simulated_safe_insets.get("top", 0.0))),
			"right": maxf(0.0, float(simulated_safe_insets.get("right", 0.0))),
			"bottom": maxf(0.0, float(simulated_safe_insets.get("bottom", 0.0))),
		}
	var result := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if not is_mobile():
		return result
	var screen_size := Vector2(DisplayServer.screen_get_size())
	var safe_area := Rect2(DisplayServer.get_display_safe_area())
	if screen_size.x <= 1.0 or screen_size.y <= 1.0 or safe_area.size.x <= 1.0 or safe_area.size.y <= 1.0:
		return result
	var vp_size := get_viewport_size()
	var sx := vp_size.x / screen_size.x
	var sy := vp_size.y / screen_size.y
	result["left"] = clampf(safe_area.position.x * sx, 0.0, vp_size.x * 0.12)
	result["top"] = clampf(safe_area.position.y * sy, 0.0, vp_size.y * 0.12)
	result["right"] = clampf(maxf(0.0, screen_size.x - (safe_area.position.x + safe_area.size.x)) * sx, 0.0, vp_size.x * 0.12)
	result["bottom"] = clampf(maxf(0.0, screen_size.y - (safe_area.position.y + safe_area.size.y)) * sy, 0.0, vp_size.y * 0.12)
	return result


func get_platform_profile_name() -> String:
	if is_android():
		return "android"
	if is_ios():
		return "ios"
	if is_windows():
		return "windows"
	return "desktop"


func get_recommended_quality_preset() -> int:
	if is_mobile():
		if OS.get_processor_count() <= 4:
			return 0
		return 1
	return 1


func is_app_paused() -> bool:
	return _is_app_paused


func set_test_override(mode: int, touch_mode: int = -1) -> void:
	platform_override = mode
	touch_override = touch_mode
	_apply_dynamic_content_scale()
	platform_profile_changed.emit()
	notify_viewport_changed(true)


func clear_test_overrides() -> void:
	platform_override = PlatformOverride.AUTO
	touch_override = -1
	simulated_safe_insets = {}
	_apply_dynamic_content_scale()
	platform_profile_changed.emit()
	notify_viewport_changed(true)


func simulate_lifecycle_pause() -> void:
	_trigger_lifecycle_pause()


func simulate_lifecycle_resume() -> void:
	_trigger_lifecycle_resume()


func simulate_back_request() -> void:
	back_requested.emit()


func get_diagnostics() -> Dictionary:
	var s := get_viewport_size()
	return {
		"profile": get_platform_profile_name(),
		"is_mobile": is_mobile(),
		"is_android": is_android(),
		"is_windows": is_windows(),
		"has_touchscreen": has_touchscreen(),
		"has_mouse_keyboard": has_mouse_keyboard(),
		"is_portrait": is_portrait(),
		"ui_tier": get_ui_scale_tier(),
		"viewport": [int(s.x), int(s.y)],
		"min_touch_target": get_min_touch_target(),
		"safe_insets": get_safe_insets(),
		"app_paused": _is_app_paused,
	}
