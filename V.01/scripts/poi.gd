extends Area3D

signal poi_clicked(poi_data: Dictionary)

var poi_data: Dictionary = {}
var _base_scale: Vector3 = Vector3.ONE
var _hover: bool = false

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func _ready():
	# Visual setup
	_base_scale = scale
	input_ray_pickable = true

	# Create a glowing material for the POI dot
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.8, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.8, 1.0)
	mat.emission_energy_multiplier = 2.0
	mesh_instance.material_override = mat

func setup(data: Dictionary, moon_radius: float):
	poi_data = data
	var lat = deg_to_rad(data["latitude"])
	var lon = deg_to_rad(data["longitude"])

	# Convert lat/long to 3D position on sphere surface
	var pos = Vector3.ZERO
	pos.x = moon_radius * cos(lat) * sin(lon)
	pos.y = moon_radius * sin(lat)
	pos.z = moon_radius * cos(lat) * cos(lon)

	global_position = pos

	# Orient the POI to face outward from the moon center
	look_at(pos * 2.0, Vector3.UP)

func _on_mouse_entered():
	_hover = true
	scale = _base_scale * 1.4

func _on_mouse_exited():
	_hover = false
	scale = _base_scale

func _input_event(_camera: Camera3D, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		poi_clicked.emit(poi_data)
		get_viewport().set_input_as_handled()
	# Touch tap
	if event is InputEventScreenTouch and event.pressed:
		poi_clicked.emit(poi_data)
		get_viewport().set_input_as_handled()
