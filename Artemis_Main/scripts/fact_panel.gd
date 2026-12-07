extends PanelContainer

signal dismissed
signal minigame_requested(game: Dictionary)

const PANEL_MARGIN := 18.0
const OPEN_SCALE := 0.12

@onready var title_label: Label = %TitleLabel
@onready var coordinates: Label = %Coordinates
@onready var facts_container: VBoxContainer = %FactsContainer
@onready var close_button: Button = %CloseButton
@onready var scroll: ScrollContainer = %Scroll

@onready var play_button: Button = %PlayButton
@onready var game_status: Label = %GameStatus

var _tween: Tween
var _minigame: Dictionary = {}


func _ready() -> void:
	close_button.pressed.connect(hide_panel)
	play_button.pressed.connect(_request_minigame)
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

	for fact in data.get("facts", []):
		facts_container.add_child(_exhibit_label(fact, 19, Color("#d8e5ef")))

	var timeline: Array = data.get("timeline", [])
	var statistics: Array = data.get("statistics", [])
	_populate_exhibit_section("Mission timeline", timeline, "date", "event")
	_populate_exhibit_section("By the numbers", statistics, "label", "value")


	_minigame = data.get("minigame", {})
	play_button.visible = not _minigame.is_empty()
	play_button.text = "Play %s" % _minigame.get("name", "")
	game_status.hide()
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


func _populate_exhibit_section(
	heading: String, entries: Array, caption_key: String, detail_key: String
) -> void:
	if entries.is_empty():
		return

	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 10)
	facts_container.add_child(section)
	section.add_child(HSeparator.new())
	section.add_child(_exhibit_label(heading, 20, Color("#f5faff")))

	for entry in entries:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		section.add_child(row)
		row.add_child(_exhibit_label(entry[caption_key], 15, Color("#7aebe0")))
		row.add_child(_exhibit_label(entry[detail_key], 19, Color("#d8e5ef")))


func _exhibit_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", 5)
	label.add_theme_color_override("font_color", color)
	return label


func _request_minigame() -> void:
	if _minigame.is_empty():
		return
	game_status.hide()
	minigame_requested.emit(_minigame)


func show_game_error(message: String) -> void:
	game_status.text = message
	game_status.show()


func hide_panel() -> void:
	dismissed.emit()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_tween.tween_callback(hide)


func _format_coordinate(value: float, positive: String, negative: String) -> String:
	return "%.2f° %s" % [absf(value), negative if value < 0.0 else positive]
