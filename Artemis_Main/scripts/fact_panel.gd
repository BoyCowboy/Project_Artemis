extends PanelContainer

const PANEL_MARGIN := 18.0
const OPEN_SCALE := 0.12

@onready var title_label: Label = %TitleLabel
@onready var coordinates: Label = %Coordinates
@onready var facts_container: VBoxContainer = %FactsContainer
@onready var close_button: Button = %CloseButton
@onready var scroll: ScrollContainer = %Scroll

var _tween: Tween


func _ready() -> void:
	close_button.pressed.connect(hide_panel)
	get_viewport().size_changed.connect(_layout_panel)
	_layout_panel()


func _layout_panel() -> void:
	var available := get_viewport_rect().size
	var margin := minf(PANEL_MARGIN, available.x * 0.04)
	var width_fraction := 0.46 if available.x >= 720.0 else 0.66
	position = Vector2(margin, margin)
	size = Vector2(minf(520.0, available.x * width_fraction), available.y - margin * 2.0)


func show_fact(data: Dictionary, marker_position: Vector2) -> void:
	title_label.text = data["name"]
	coordinates.text = "%s  /  %s" % [
		_format_coordinate(data["latitude"], "N", "S"),
		_format_coordinate(data["longitude"], "E", "W"),
	]

	for child in facts_container.get_children():
		facts_container.remove_child(child)
		child.queue_free()

	for fact in data["facts"]:
		var fact_label := Label.new()
		fact_label.text = fact
		fact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fact_label.add_theme_font_size_override("font_size", 19)
		fact_label.add_theme_constant_override("line_spacing", 5)
		fact_label.add_theme_color_override("font_color", Color("#d8e5ef"))
		facts_container.add_child(fact_label)

	scroll.scroll_vertical = 0
	if _tween:
		_tween.kill()
	_layout_panel()

	# Offset the scaled panel so its center starts at the selected marker.
	pivot_offset = size * 0.5
	var resting_position := position
	position = marker_position - pivot_offset
	scale = Vector2.ONE * OPEN_SCALE
	modulate.a = 0.0
	show()

	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", resting_position, 0.34)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.34)
	_tween.tween_property(self, "modulate:a", 1.0, 0.22)
	_tween.chain().tween_callback(_layout_panel)


func hide_panel() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_tween.tween_callback(hide)


func _format_coordinate(value: float, positive: String, negative: String) -> String:
	return "%.2f° %s" % [absf(value), negative if value < 0.0 else positive]
