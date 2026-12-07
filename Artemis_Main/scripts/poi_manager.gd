extends Node3D

signal show_fact(data: Dictionary, marker_position: Vector2)

# Match the actual case of the Scenes directory (important on Linux and exports).
const POI_SCENE = preload("res://Scenes/poi.tscn")

@export var moon_radius: float = 4.0

var _poi_data: Array = []
var _selected_poi: Area3D

func _ready():
	_load_data()
	_spawn_pois()

func _load_data():
	var file = FileAccess.open("res://data/moon_facts.json", FileAccess.READ)
	if file == null:
		push_error("Cannot open moon_facts.json: %s" % error_string(FileAccess.get_open_error()))
		return

	var json = JSON.new()
	var error = json.parse(file.get_as_text())
	if error != OK:
		push_error("Failed to parse moon_facts.json at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return

	if not json.data is Dictionary or not json.data.has("pois") or not json.data["pois"] is Array:
		push_error("moon_facts.json must contain a 'pois' array.")
		return

	_poi_data = json.data["pois"]

func _spawn_pois():
	for data in _poi_data:
		if not data is Dictionary:
			push_warning("Skipping malformed POI entry (expected an object).")
			continue
		if not data.has_all(["name", "latitude", "longitude", "facts"]):
			push_warning("Skipping POI missing required fields.")
			continue

		var poi = POI_SCENE.instantiate()
		add_child(poi)
		poi.setup(data, moon_radius)
		poi.poi_clicked.connect(_on_poi_clicked.bind(poi))

func _on_poi_clicked(data: Dictionary, poi: Area3D):
	clear_selection()
	_selected_poi = poi
	_selected_poi.set_selected(true)
	var camera := get_viewport().get_camera_3d()
	show_fact.emit(data, camera.unproject_position(poi.global_position))


func get_selected_poi() -> Area3D:
	return _selected_poi if is_instance_valid(_selected_poi) else null


func clear_selection() -> void:
	if is_instance_valid(_selected_poi):
		_selected_poi.set_selected(false)
	_selected_poi = null
