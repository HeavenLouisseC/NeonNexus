class_name CityCamera
extends Node3D

## Smooth elevated isometric/3D camera controller for NEON NEXUS.
## Supports WASD/Arrow pan, Middle/Right-mouse ground drag, Q/E rotation, wheel zoom, and smooth focus.

@export var pan_speed: float = 34.0
@export var rotate_speed: float = 1.65
@export var zoom_step: float = 5.5
@export var min_zoom: float = 18.0
@export var max_zoom: float = 82.0
@export var bounds_x: float = 48.0
@export var bounds_z: float = 40.0
@export var menu_orbit_mode: bool = false

var _yaw_pivot: Node3D
var _pitch_pivot: Node3D
var _camera: Camera3D

var _target_pos: Vector3 = Vector3(-16.0, 0.0, 14.0)
var _target_yaw: float = deg_to_rad(-38.0)
var _target_zoom: float = 42.0

var _dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO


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


func reset_view() -> void:
	_target_pos = Vector3(-16.0, 0.0, 14.0)
	_target_yaw = deg_to_rad(-38.0)
	_target_zoom = 42.0


func focus_on(world_pos: Vector3, zoom_level: float = 30.0) -> void:
	_target_pos = Vector3(
		clampf(world_pos.x, -bounds_x, bounds_x),
		0.0,
		clampf(world_pos.z, -bounds_z, bounds_z)
	)
	_target_zoom = clampf(zoom_level, min_zoom, max_zoom)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if menu_orbit_mode:
		_target_yaw += delta * 0.12
		position = position.lerp(_target_pos, clampf(delta * 4.0, 0.0, 1.0))
		_yaw_pivot.rotation.y = lerp_angle(_yaw_pivot.rotation.y, _target_yaw, clampf(delta * 4.0, 0.0, 1.0))
		_camera.position.z = lerpf(_camera.position.z, _target_zoom, clampf(delta * 4.0, 0.0, 1.0))
		return

	var sens_val: Variant = AudioManager.get("camera_sensitivity") if AudioManager != null else 1.0
	var sens: float = float(sens_val) if sens_val != null else 1.0
	# Keyboard directional pan relative to current yaw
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
		var delta_move: Vector3 = (right * move_input.x + forward * move_input.y) * pan_speed * zoom_scale * sens * delta
		_target_pos.x = clampf(_target_pos.x + delta_move.x, -bounds_x, bounds_x)
		_target_pos.z = clampf(_target_pos.z + delta_move.z, -bounds_z, bounds_z)

	if Input.is_action_pressed("cam_rotate_left"):
		_target_yaw += rotate_speed * sens * delta
	if Input.is_action_pressed("cam_rotate_right"):
		_target_yaw -= rotate_speed * sens * delta

	var smooth: float = clampf(delta * 10.0, 0.0, 1.0)
	position = position.lerp(_target_pos, smooth)
	_yaw_pivot.rotation.y = lerp_angle(_yaw_pivot.rotation.y, _target_yaw, smooth)
	_camera.position.z = lerpf(_camera.position.z, _target_zoom, smooth)


func _unhandled_input(event: InputEvent) -> void:
	if menu_orbit_mode:
		return
	if event.is_action_pressed("cam_reset"):
		reset_view()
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
		var sens_val: Variant = AudioManager.get("camera_sensitivity") if AudioManager != null else 1.0
		var sens: float = float(sens_val) if sens_val != null else 1.0
		var yaw_basis := Basis(Vector3.UP, _yaw_pivot.rotation.y)
		var zoom_scale: float = _target_zoom * 0.00145 * sens
		var move: Vector3 = (-yaw_basis.x * delta_px.x - yaw_basis.z * delta_px.y * 1.25) * zoom_scale
		_target_pos.x = clampf(_target_pos.x + move.x, -bounds_x, bounds_x)
		_target_pos.z = clampf(_target_pos.z + move.z, -bounds_z, bounds_z)
