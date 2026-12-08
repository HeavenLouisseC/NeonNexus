class_name CityCamera
extends Node3D

## Smooth elevated isometric/3D camera controller for NEON NEXUS.
## Desktop: WASD/Arrow pan, Middle/Right-mouse ground drag, Q/E rotation, R reset, wheel zoom.
## Mobile/Touch: 1-finger drag pan, 2-finger pinch zoom, gentle 2-finger twist yaw, bounded clamping.

@export var pan_speed: float = 34.0
@export var rotate_speed: float = 1.65
@export var zoom_step: float = 5.5
@export var min_zoom: float = 18.0
@export var max_zoom: float = 82.0
@export var bounds_x: float = 48.0
@export var bounds_z: float = 40.0
@export var menu_orbit_mode: bool = false
@export var touch_drag_deadzone_px: float = 12.0
@export var pinch_zoom_sensitivity: float = 0.085
@export var touch_twist_rotate_enabled: bool = true

var _yaw_pivot: Node3D
var _pitch_pivot: Node3D
var _camera: Camera3D

var _target_pos: Vector3 = Vector3(-16.0, 0.0, 14.0)
var _target_yaw: float = deg_to_rad(-38.0)
var _target_zoom: float = 42.0

var _dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO

# Multi-touch tracking state
var _touch_points: Dictionary = {} # touch_index: int -> Vector2
var _touch_start_points: Dictionary = {} # touch_index: int -> Vector2
var _touch_gesture_active: bool = false
var _touch_pinch_active: bool = false
var _last_pinch_distance: float = 0.0
var _last_pinch_angle: float = 0.0
var _last_gesture_end_msec: int = -10000


func _ready() -> void:
	_yaw_pivot = get_node_or_null("YawPivot")
	if _yaw_pivot == null:
		_yaw_pivot = Node3D.new()
		_yaw_pivot.name = "YawPivot"
		add_child(_yaw_pivot)

	_pitch_pivot = _yaw_pivot.get_node_or_null("PitchPivot")
	if _pitch_pivot == null:
		_pitch_pivot = Node3D.new()
		_pitch_pivot.name = "PitchPivot"
		_yaw_pivot.add_child(_pitch_pivot)

	_camera = _pitch_pivot.get_node_or_null("Camera3D")
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		_camera.fov = 38.0
		_camera.near = 0.5
		_camera.far = 380.0
		_pitch_pivot.add_child(_camera)

	_camera.current = true
	_pitch_pivot.rotation_degrees = Vector3(-42.0, 0.0, 0.0)
	if menu_orbit_mode:
		_target_pos = Vector3(0.0, 2.0, 0.0)
		_target_zoom = 58.0
	position = _target_pos
	_yaw_pivot.rotation.y = _target_yaw
	_camera.position = Vector3(0.0, 0.0, _target_zoom)


func get_camera() -> Camera3D:
	return _camera


func get_target_pos() -> Vector3:
	return _target_pos


func get_target_zoom() -> float:
	return _target_zoom


func get_target_yaw() -> float:
	return _target_yaw


func reset_view() -> void:
	_target_pos = Vector3(-16.0, 0.0, 14.0)
	_target_yaw = deg_to_rad(-38.0)
	_target_zoom = 42.0


func rotate_step(delta_yaw: float) -> void:
	_target_yaw += delta_yaw


func zoom_by(delta_zoom: float) -> void:
	_target_zoom = clampf(_target_zoom + delta_zoom, min_zoom, max_zoom)


func focus_on(world_pos: Vector3, zoom_level: float = 30.0) -> void:
	_target_pos = Vector3(
		clampf(world_pos.x, -bounds_x, bounds_x),
		0.0,
		clampf(world_pos.z, -bounds_z, bounds_z)
	)
	_target_zoom = clampf(zoom_level, min_zoom, max_zoom)


func clear_touch_state() -> void:
	_touch_points.clear()
	_touch_start_points.clear()
	_touch_gesture_active = false
	_touch_pinch_active = false
	_last_pinch_distance = 0.0
	_last_pinch_angle = 0.0


func is_touch_gesture_active() -> bool:
	return _touch_gesture_active or _touch_pinch_active or _touch_points.size() >= 2


func was_recent_gesture(window_ms: int = 160) -> bool:
	if is_touch_gesture_active():
		return true
	return (Time.get_ticks_msec() - _last_gesture_end_msec) < window_ms


func _get_sensitivity() -> float:
	var sens_val: Variant = AudioManager.get("camera_sensitivity") if AudioManager != null else 1.0
	return float(sens_val) if sens_val != null else 1.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var safe_delta: float = clampf(delta, 0.0, 0.1)
	if menu_orbit_mode:
		_target_yaw += safe_delta * 0.12
		position = position.lerp(_target_pos, clampf(safe_delta * 4.0, 0.0, 1.0))
		_yaw_pivot.rotation.y = lerp_angle(_yaw_pivot.rotation.y, _target_yaw, clampf(safe_delta * 4.0, 0.0, 1.0))
		_camera.position.z = lerpf(_camera.position.z, _target_zoom, clampf(safe_delta * 4.0, 0.0, 1.0))
		return

	var sens: float = _get_sensitivity()
	# Keyboard directional pan relative to current yaw (Windows PC / hardware keyboard)
	var move_input := Vector2.ZERO
	if Input.is_action_pressed("cam_forward"):
		move_input.y -= 1.0
	if Input.is_action_pressed("cam_back"):
		move_input.y += 1.0
	if Input.is_action_pressed("cam_left"):
		move_input.x -= 1.0
	if Input.is_action_pressed("cam_right"):
		move_input.x += 1.0

	if move_input.length_squared() > 0.001:
		move_input = move_input.normalized()
		var yaw_basis := Basis(Vector3.UP, _yaw_pivot.rotation.y)
		var forward := yaw_basis.z
		var right := yaw_basis.x
		var zoom_scale: float = lerpf(0.65, 1.6, (_target_zoom - min_zoom) / maxf(1.0, max_zoom - min_zoom))
		var delta_move: Vector3 = (right * move_input.x + forward * move_input.y) * pan_speed * zoom_scale * sens * safe_delta
		_target_pos.x = clampf(_target_pos.x + delta_move.x, -bounds_x, bounds_x)
		_target_pos.z = clampf(_target_pos.z + delta_move.z, -bounds_z, bounds_z)

	if Input.is_action_pressed("cam_rotate_left"):
		_target_yaw += rotate_speed * sens * safe_delta
	if Input.is_action_pressed("cam_rotate_right"):
		_target_yaw -= rotate_speed * sens * safe_delta

	var smooth: float = clampf(safe_delta * 10.0, 0.0, 1.0)
	position = position.lerp(_target_pos, smooth)
	_yaw_pivot.rotation.y = lerp_angle(_yaw_pivot.rotation.y, _target_yaw, smooth)
	_camera.position.z = lerpf(_camera.position.z, _target_zoom, smooth)


func handle_touch_event(event: InputEvent) -> bool:
	if menu_orbit_mode:
		return false

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_touch_points[st.index] = st.position
			_touch_start_points[st.index] = st.position
			if _touch_points.size() >= 2:
				_touch_pinch_active = true
				_touch_gesture_active = true
				var keys: Array = _touch_points.keys()
				var p0: Vector2 = _touch_points[keys[0]]
				var p1: Vector2 = _touch_points[keys[1]]
				_last_pinch_distance = p0.distance_to(p1)
				_last_pinch_angle = (p1 - p0).angle()
		else:
			_touch_points.erase(st.index)
			_touch_start_points.erase(st.index)
			if _touch_points.size() < 2 and _touch_pinch_active:
				_touch_pinch_active = false
				_last_pinch_distance = 0.0
				_last_gesture_end_msec = Time.get_ticks_msec()
				for k in _touch_points:
					_touch_start_points[k] = _touch_points[k]
			if _touch_points.is_empty():
				if _touch_gesture_active:
					_last_gesture_end_msec = Time.get_ticks_msec()
				_touch_gesture_active = false
		return _touch_gesture_active or _touch_pinch_active

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if not _touch_points.has(sd.index):
			_touch_points[sd.index] = sd.position
			_touch_start_points[sd.index] = sd.position
		var prev_pos: Vector2 = _touch_points[sd.index]
		_touch_points[sd.index] = sd.position
		var sens: float = _get_sensitivity()

		if _touch_points.size() == 1 and not _touch_pinch_active:
			var start_pos: Vector2 = _touch_start_points.get(sd.index, sd.position)
			if not _touch_gesture_active:
				if sd.position.distance_to(start_pos) < touch_drag_deadzone_px:
					return false
				_touch_gesture_active = true
			var delta_px: Vector2 = sd.relative if sd.relative.length_squared() > 0.0001 else (sd.position - prev_pos)
			var yaw_basis := Basis(Vector3.UP, _yaw_pivot.rotation.y)
			var zoom_scale: float = _target_zoom * 0.00165 * sens
			var move: Vector3 = (-yaw_basis.x * delta_px.x - yaw_basis.z * delta_px.y * 1.25) * zoom_scale
			_target_pos.x = clampf(_target_pos.x + move.x, -bounds_x, bounds_x)
			_target_pos.z = clampf(_target_pos.z + move.z, -bounds_z, bounds_z)
			return true

		if _touch_points.size() >= 2:
			_touch_gesture_active = true
			_touch_pinch_active = true
			var keys: Array = _touch_points.keys()
			var p0: Vector2 = _touch_points[keys[0]]
			var p1: Vector2 = _touch_points[keys[1]]
			var dist: float = p0.distance_to(p1)
			var angle: float = (p1 - p0).angle()
			if _last_pinch_distance > 1.0:
				var delta_dist: float = dist - _last_pinch_distance
				_target_zoom = clampf(_target_zoom - delta_dist * pinch_zoom_sensitivity * sens, min_zoom, max_zoom)
			if touch_twist_rotate_enabled and _last_pinch_distance > 1.0:
				var delta_angle: float = wrapf(angle - _last_pinch_angle, -PI, PI)
				if absf(delta_angle) > 0.008 and absf(delta_angle) < 0.45:
					_target_yaw += delta_angle * 0.85 * sens
			_last_pinch_distance = dist
			_last_pinch_angle = angle
			return true

	return false


func _unhandled_input(event: InputEvent) -> void:
	if menu_orbit_mode:
		return
	if event.is_action_pressed("cam_reset"):
		reset_view()
		return

	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		handle_touch_event(event)
		return

	# Ignore touch-emulated mouse events so mobile touch never double-fires mouse camera drag
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		var over_ui: bool = get_viewport().gui_get_hovered_control() != null
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and not over_ui:
			_target_zoom = clampf(_target_zoom - zoom_step, min_zoom, max_zoom)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and not over_ui:
			_target_zoom = clampf(_target_zoom + zoom_step, min_zoom, max_zoom)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_RIGHT and GameState.placement_business_id.is_empty()):
			if mb.pressed and not over_ui:
				_dragging = true
				_last_mouse_pos = mb.position
			elif not mb.pressed:
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		var delta_px: Vector2 = mm.position - _last_mouse_pos
		_last_mouse_pos = mm.position
		var sens: float = _get_sensitivity()
		var yaw_basis := Basis(Vector3.UP, _yaw_pivot.rotation.y)
		var zoom_scale: float = _target_zoom * 0.00145 * sens
		var move: Vector3 = (-yaw_basis.x * delta_px.x - yaw_basis.z * delta_px.y * 1.25) * zoom_scale
		_target_pos.x = clampf(_target_pos.x + move.x, -bounds_x, bounds_x)
		_target_pos.z = clampf(_target_pos.z + move.z, -bounds_z, bounds_z)
