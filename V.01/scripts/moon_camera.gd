extends Node3D

@export var distance: float = 10.0
@export var min_distance: float = 6.0
@export var max_distance: float = 20.0
@export var rotation_speed: float = 0.005
@export var zoom_speed: float = 0.5
@export_range(0.1, 2.0, 0.05) var pinch_sensitivity: float = 1.0
@export var inertia_decay: float = 0.95
@export var min_pitch: float = -89.0
@export var max_pitch: float = 89.0

var _yaw: float = 0.0
var _pitch: float = 0.0
var _is_dragging: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _last_motion_ms: int = 0

# Touch support
var _touch_positions: Dictionary = {}  # finger_index -> position
var _prev_touch_distance: float = -1.0

@onready var camera: Camera3D = $Camera3D

func _ready():
	_update_camera_position()

func _input(event: InputEvent):
	# Observe releases even when UI consumes them.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_is_dragging = false
	if event is InputEventScreenTouch and not event.pressed and _touch_positions.has(event.index):
		var was_multi_touch: bool = _touch_positions.size() > 1
		_touch_positions.erase(event.index)
		_reset_pinch_baseline()
		if was_multi_touch or event.canceled:
			_velocity = Vector2.ZERO

func _unhandled_input(event: InputEvent):
	# Avoid processing both physical and emulated camera gestures.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	# --- Mouse Input ---
	if event is InputEventMouseButton and _touch_positions.is_empty():
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_is_dragging = event.pressed
				if event.pressed:
					_velocity = Vector2.ZERO
			MOUSE_BUTTON_WHEEL_UP:
				distance = clamp(distance - zoom_speed, min_distance, max_distance)
				_update_camera_position()
			MOUSE_BUTTON_WHEEL_DOWN:
				distance = clamp(distance + zoom_speed, min_distance, max_distance)
				_update_camera_position()

	if event is InputEventMouseMotion and _is_dragging and _touch_positions.is_empty():
		_apply_rotation(event.relative)

	# --- Touch Input ---
	if event is InputEventScreenTouch and event.pressed:
		_is_dragging = false
		_velocity = Vector2.ZERO
		_touch_positions[event.index] = event.position
		_reset_pinch_baseline()

	if event is InputEventScreenDrag:
		if not _touch_positions.has(event.index):
			return
		var previous_position: Vector2 = _touch_positions[event.index]
		_touch_positions[event.index] = event.position

		if _touch_positions.size() == 1:
			_apply_rotation(event.position - previous_position)
		elif _touch_positions.size() == 2:
			_velocity = Vector2.ZERO
			var current_distance: float = _get_pinch_distance()
			# Ignore nearly coincident fingers to avoid unstable ratios.
			if _prev_touch_distance >= 8.0 and current_distance >= 8.0:
				var ratio: float = _prev_touch_distance / current_distance
				distance = clampf(distance * pow(ratio, pinch_sensitivity), min_distance, max_distance)
				_update_camera_position()
			_prev_touch_distance = current_distance
		else:
			# Three or more fingers pause camera gestures.
			_velocity = Vector2.ZERO
			_prev_touch_distance = -1.0

func _get_pinch_distance() -> float:
	var touches: Array = _touch_positions.values()
	var first: Vector2 = touches[0]
	var second: Vector2 = touches[1]
	return first.distance_to(second)

func _reset_pinch_baseline():
	_prev_touch_distance = -1.0
	if _touch_positions.size() == 2:
		_prev_touch_distance = _get_pinch_distance()

func _apply_rotation(delta: Vector2):
	_yaw -= delta.x * rotation_speed
	_pitch -= delta.y * rotation_speed
	_pitch = clamp(_pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
	_velocity = delta * rotation_speed
	_last_motion_ms = Time.get_ticks_msec()
	_update_camera_position()

func _process(delta: float):
	# Preserve playful swipe inertia, but stop coasting while held.
	if _is_dragging or not _touch_positions.is_empty():
		if Time.get_ticks_msec() - _last_motion_ms > 100:
			_velocity = Vector2.ZERO
		return
	if _velocity.length() > 0.0001:
		var decay: float = clampf(inertia_decay, 0.0, 0.9999)
		var frame_decay: float = pow(decay, delta * 60.0)
		var travel: float = (1.0 - frame_decay) / (1.0 - decay)
		_yaw -= _velocity.x * travel
		_pitch -= _velocity.y * travel
		_pitch = clampf(_pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
		_velocity *= frame_decay
		_update_camera_position()

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_is_dragging = false
		_touch_positions.clear()
		_prev_touch_distance = -1.0
		_velocity = Vector2.ZERO

func _update_camera_position():
	var offset = Vector3.ZERO
	offset.x = distance * cos(_pitch) * sin(_yaw)
	offset.y = distance * sin(_pitch)
	offset.z = distance * cos(_pitch) * cos(_yaw)

	camera.global_position = offset
	camera.look_at(Vector3.ZERO, Vector3.UP)
	
	
