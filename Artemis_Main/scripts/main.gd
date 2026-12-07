extends Node3D

@onready var poi_manager: Node3D = $POIManager
@onready var fact_panel: PanelContainer = $UI/FactPanel
@onready var poi_connector: Line2D = $UI/POIConnector
@onready var hint_label: Label = $UI/HintLabel

func _ready():
	poi_manager.show_fact.connect(fact_panel.show_fact)
	fact_panel.dismissed.connect(poi_manager.clear_selection)

	# Fade out hint after a few seconds
	var tween = create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(hint_label, "modulate:a", 0.0, 1.5)
	tween.tween_callback(func(): hint_label.visible = false)

func _process(_delta: float) -> void:
	var selected_poi: Area3D = poi_manager.get_selected_poi()
	var camera := get_viewport().get_camera_3d()
	if not fact_panel.visible or selected_poi == null or camera == null:
		poi_connector.hide()
		return
	if camera.is_position_behind(selected_poi.global_position) or not selected_poi.is_on_visible_side(camera):
		poi_connector.hide()
		return

	var marker := camera.unproject_position(selected_poi.global_position)
	if not get_viewport().get_visible_rect().has_point(marker):
		poi_connector.hide()
		return

	# The animated panel transform includes its scale and pivot.
	var bounds := fact_panel.get_global_transform() * Rect2(Vector2.ZERO, fact_panel.size)
	var edge := marker.clamp(bounds.position, bounds.end)
	if marker.distance_squared_to(edge) < 1.0:
		poi_connector.hide()
		return

	poi_connector.set_point_position(0, marker)
	poi_connector.set_point_position(1, edge)
	poi_connector.self_modulate.a = fact_panel.modulate.a
	poi_connector.show()


func _setup_environment():
	var env = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.02, 0.05) # Deep space
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.1, 0.1, 0.15)
	environment.ambient_light_energy = 0.3
	env.environment = environment
