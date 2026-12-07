extends Node3D

@onready var poi_manager: Node3D = $POIManager
@onready var fact_panel: PanelContainer = $UI/FactPanel
@onready var hint_label: Label = $UI/HintLabel

func _ready():
	poi_manager.show_fact.connect(fact_panel.show_fact)
	fact_panel.dismissed.connect(poi_manager.clear_selection)

	# Fade out hint after a few seconds
	var tween = create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(hint_label, "modulate:a", 0.0, 1.5)
	tween.tween_callback(func(): hint_label.visible = false)

func _setup_environment():
	var env = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.02, 0.02, 0.05) # Deep space
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.1, 0.1, 0.15)
	environment.ambient_light_energy = 0.3
	env.environment = environment
