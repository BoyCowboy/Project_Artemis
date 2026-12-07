extends Node3D

@onready var poi_manager: Node3D = $POIManager
@onready var fact_panel: PanelContainer = $UI/FactPanel
@onready var poi_connector: Line2D = $UI/POIConnector
@onready var hint_label: Label = $UI/HintLabel

@onready var exhibit_ui: CanvasLayer = $UI
@onready var game_layer: CanvasLayer = $GameLayer
@onready var game_viewport: SubViewport = %GameViewport
@onready var game_title: Label = %GameTitle
@onready var back_button: Button = %BackButton

func _ready():
	poi_manager.show_fact.connect(fact_panel.show_fact)
	fact_panel.dismissed.connect(poi_manager.clear_selection)
	fact_panel.minigame_requested.connect(_launch_minigame)
	back_button.pressed.connect(_return_to_moon)

	# Fade out hint after a few seconds
	var tween = create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(hint_label, "modulate:a", 0.0, 1.5)
	tween.tween_callback(func(): hint_label.visible = false)

func _launch_minigame(game: Dictionary) -> void:
	if game_layer.visible:
		return

	var path: String = game["scene"]
	var scene: PackedScene
	if ResourceLoader.exists(path, "PackedScene"):
		scene = ResourceLoader.load(path, "PackedScene") as PackedScene
	if scene == null or not scene.can_instantiate():
		fact_panel.show_game_error("This game is unavailable.")
		push_warning("Unable to launch minigame scene: %s" % path)
		return

	var instance := scene.instantiate()
	if instance.has_signal("exit_requested"):
		instance.connect("exit_requested", _return_to_moon, CONNECT_DEFERRED)
	game_title.text = game["name"]
	exhibit_ui.hide()
	# Pause Moon controls while the separate viewport receives game input.
	process_mode = Node.PROCESS_MODE_DISABLED
	game_layer.show()
	game_viewport.add_child(instance)


func _return_to_moon() -> void:
	if not game_layer.visible:
		return

	for game in game_viewport.get_children():
		game_viewport.remove_child(game)
		game.queue_free()
	game_layer.hide()
	process_mode = Node.PROCESS_MODE_INHERIT
	exhibit_ui.show()
	fact_panel.play_button.grab_focus()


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
