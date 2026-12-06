extends Node3D

signal show_fact(data: Dictionary)

const POI_SCENE = preload("res://scenes/poi.tscn")

@export var moon_radius: float = 4.0

var _poi_data: Array = []

func _ready():
	_load_data()
	_spawn_pois()

func _load_data():
	var file = FileAccess.open("res://data/moon_facts.json", FileAccess.READ)
	var json = JSON.new()
	var error = json.parse(file.get_as_text())
	if error == OK:
		_poi_data = json.data["pois"]
	else:
		push_error("Failed to parse moon_facts.json")

func _spawn_pois():
	for data in _poi_data:
		var poi = POI_SCENE.instantiate()
		add_child(poi)
		poi.setup(data, moon_radius)
		poi.poi_clicked.connect(_on_poi_clicked)

func _on_poi_clicked(data: Dictionary):
	show_fact.emit(data)
