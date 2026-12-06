extends Node3D

@export var distance: float = 10.0
@export var min_distance: float = 6.0
@export var max_distance: float = 20.0
@export var rotation_speed: float = 0.005
@export var zoom_speed: float = 0.5
@export var inertia_decay: float = 0.95
@export var min_pitch: float = -89.0
@export var max_pitch: float = 89.0

var _yaw: float = 0.0
var _pitch: float = 0.0
var _is_dragging: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _last_drag_delta: Vector2 = Vector2.ZERO

# Touch support
var _touch_positions: Dictionary = {}  # finger_index -> position
var _prev_touch_distance: float = -1.0

@onready var camera: Camera3D = $Camera3D

func _ready():
	_update_camera_position()

func _unhandled_input(event: InputEvent):
	# --- Mouse Input ---
	if event is InputEventMouseButton:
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

	if event is InputEventMouseMotion and _is_dragging:
		_last_drag_delta = event.relative
		_apply_rotation(event.relative)

	# --- Touch Input ---
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_positions[event.index] = event.position
		else:
			_touch_positions.erase(event.index)
			_prev_touch_distance = -1.0
			if _touch_positions.size() == 0:
				_is_dragging = false

	if event is InputEventScreenDrag:
		_touch_positions[event.index] = event.position

		if _touch_positions.size() == 1:
			# Single finger drag = rotate
			_is_dragging = true
			_last_drag_delta = event.relative
			_apply_rotation(event.relative)

		elif _touch_positions.size() == 2:
			# Pinch to zoom
			var touches = _touch_positions.values()
			var current_distance = touches[0].distance_to(touches[1])
			if _prev_touch_distance > 0:
				var delta = _prev_touch_distance - current_distance
				distance = clamp(distance + delta * 0.01, min_distance, max_distance)
				_update_camera_position()
			_prev_touch_distance = current_distance

func _apply_rotation(delta: Vector2):
	_yaw -= delta.x * rotation_speed
	_pitch -= delta.y * rotation_speed
	_pitch = clamp(_pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
	_velocity = delta * rotation_speed
	_update_camera_position()

func _process(_delta: float):
	# Apply inertia when not dragging
	if not _is_dragging and _velocity.length() > 0.0001:
		_yaw -= _velocity.x
		_pitch -= _velocity.y
		_pitch = clamp(_pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
		_velocity *= inertia_decay
		_update_camera_position()

func _update_camera_position():
	var offset = Vector3.ZERO
	offset.x = distance * cos(_pitch) * sin(_yaw)
	offset.y = distance * sin(_pitch)
	offset.z = distance * cos(_pitch) * cos(_yaw)

	camera.global_position = offset
	camera.look_at(Vector3.ZERO, Vector3.UP)
	
	
