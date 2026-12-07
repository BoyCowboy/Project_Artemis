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
		if not _has_valid_location(data):
			push_warning("Skipping POI with an invalid name or coordinates.")
			continue
		var exhibit: Dictionary = data.duplicate()
		exhibit["facts"] = _read_section(data, "facts")
		exhibit["timeline"] = _read_section(data, "timeline", ["date", "event"])
		exhibit["statistics"] = _read_section(data, "statistics", ["label", "value"])
		exhibit.erase("minigame")
		if data.has("minigame"):
			var game = data["minigame"]
			if _has_text_fields(game, ["name", "scene"]) and game["scene"].begins_with("res://") and game["scene"].ends_with(".tscn"):
				exhibit["minigame"] = game
			else:
				push_warning("Ignoring an invalid minigame entry for %s." % data["name"])

		var poi = POI_SCENE.instantiate()
		add_child(poi)
		poi.setup(exhibit, moon_radius)
		poi.poi_clicked.connect(_on_poi_clicked.bind(poi))

func _has_valid_location(data: Variant) -> bool:
	if not _has_text_fields(data, ["name"]):
		return false
	var latitude = data.get("latitude")
	var longitude = data.get("longitude")
	return (
		(latitude is float or latitude is int) and latitude >= -90.0 and latitude <= 90.0
		and (longitude is float or longitude is int) and longitude >= -180.0 and longitude <= 180.0
	)


func _read_section(data: Dictionary, key: String, fields: Array[String] = []) -> Array:
	var entries = data.get(key, [])
	if not entries is Array:
		push_warning("Ignoring an invalid %s section for %s." % [key, data["name"]])
		return []

	var valid_entries: Array = []
	for entry in entries:
		var valid := _is_nonempty_text(entry) if fields.is_empty() else _has_text_fields(entry, fields)
		if valid:
			valid_entries.append(entry)
	if valid_entries.size() != entries.size():
		push_warning("Ignoring invalid %s entries for %s." % [key, data["name"]])
	return valid_entries


func _has_text_fields(value: Variant, fields: Array[String]) -> bool:
	if not value is Dictionary:
		return false
	for field in fields:
		if not _is_nonempty_text(value.get(field)):
			return false
	return true


func _is_nonempty_text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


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
