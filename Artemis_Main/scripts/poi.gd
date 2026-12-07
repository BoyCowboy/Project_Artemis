extends Area3D
@export var surface_offset: float = 0.15

signal poi_clicked(poi_data: Dictionary)

var poi_data: Dictionary = {}
var _base_scale: Vector3 = Vector3.ONE
var _hover: bool = false

static var _dot_texture: ImageTexture
static var _ring_texture: ImageTexture

@onready var marker_sprite: Sprite3D = $Sprite3D
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func _ready():
	_base_scale = scale
	input_ray_pickable = true

	# Hide the original sphere mesh
	mesh_instance.visible = false

	# Reuse the same two textures for every POI; picking uses the existing shape.
	if _dot_texture == null:
		_dot_texture = _create_marker_texture(false)
		_ring_texture = _create_marker_texture(true)
	marker_sprite.texture = _dot_texture
	marker_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker_sprite.pixel_size = 0.0017
	marker_sprite.shaded = false
	marker_sprite.no_depth_test = false
	marker_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR


func set_selected(selected: bool) -> void:
	marker_sprite.texture = _ring_texture if selected else _dot_texture


static func _create_marker_texture(ring: bool) -> ImageTexture:
	const RESOLUTION := 128
	const CENTER := Vector2(63.5, 63.5)
	var image := Image.create(RESOLUTION, RESOLUTION, false, Image.FORMAT_RGBA8)
	var fill := Color("#00f0e8")
	var outline := Color("#161b22")

	for y in range(RESOLUTION):
		for x in range(RESOLUTION):
			var radius := Vector2(x, y).distance_to(CENTER)
			if ring:
				if radius >= 45.0 and radius <= 57.0:
					image.set_pixel(x, y, fill if radius >= 48.0 and radius <= 54.0 else outline)
			elif radius <= 40.0:
				image.set_pixel(x, y, fill if radius <= 32.0 else outline)

	return ImageTexture.create_from_image(image)


func setup(data: Dictionary, moon_radius: float):
	poi_data = data
	var lat = deg_to_rad(data["latitude"])
	var lon = deg_to_rad(data["longitude"])

	# Position the POI slightly above the lunar surface
	var radius = moon_radius + surface_offset

	var pos = Vector3.ZERO
	pos.x = radius * cos(lat) * sin(lon)
	pos.y = radius * sin(lat)
	pos.z = radius * cos(lat) * cos(lon)

	global_position = pos

	look_at(pos * 2.0, Vector3.UP)

func _on_mouse_entered():
	_hover = true
	scale = _base_scale * 1.4

func _on_mouse_exited():
	_hover = false
	scale = _base_scale

# Track gestures independently of physics picking, which only sees events
# over the marker. A release can select only after an unhandled world press.
@export var tap_slop: float = 10.0
var _mouse_candidate: bool = false
var _mouse_start: Vector2 = Vector2.ZERO
var _touch_candidate: int = -1
var _touch_start: Vector2 = Vector2.ZERO
var _active_fingers: Dictionary = {}

func _input(event: InputEvent):
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_mouse_candidate = false
	if event is InputEventMouseMotion and _mouse_candidate:
		if event.position.distance_to(_mouse_start) > tap_slop:
			_mouse_candidate = false
	if event is InputEventScreenTouch:
		if event.pressed:
			_active_fingers[event.index] = true
			_touch_candidate = -1
			_mouse_candidate = false
		else:
			_active_fingers.erase(event.index)
			if event.canceled:
				_touch_candidate = -1
	if event is InputEventScreenDrag and event.index == _touch_candidate:
		if event.position.distance_to(_touch_start) > tap_slop:
			_touch_candidate = -1

func _unhandled_input(event: InputEvent):
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_mouse_start = event.position
		_mouse_candidate = _active_fingers.is_empty()
	if event is InputEventScreenTouch and event.pressed and _active_fingers.size() == 1:
		_touch_start = event.position
		_touch_candidate = event.index

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_mouse_candidate = false
		_touch_candidate = -1
		_active_fingers.clear()

func is_on_visible_side(camera: Camera3D) -> bool:
	# The Moon mesh has no physics collider, so check which side faces the camera.
	return global_position.dot(camera.global_position - global_position) > 0.0


func _input_event(view_camera: Camera3D, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int):
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var select_marker: bool = false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		select_marker = _mouse_candidate and event.position.distance_to(_mouse_start) <= tap_slop
		_mouse_candidate = false
	if event is InputEventScreenTouch and not event.pressed:
		select_marker = not event.canceled and event.index == _touch_candidate and _active_fingers.is_empty() and event.position.distance_to(_touch_start) <= tap_slop
		_touch_candidate = -1
	if not select_marker:
		return
	if not is_on_visible_side(view_camera):
		return
	poi_clicked.emit(poi_data)
	get_viewport().set_input_as_handled()
