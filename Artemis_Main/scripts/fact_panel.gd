extends PanelContainer


@onready var title_label: Label = $MarginContainer/VBoxContainer/HBoxContainer/TitleLabel
@onready var facts_container: VBoxContainer = $MarginContainer/VBoxContainer/FactsContainer
@onready var close_button: Button = $MarginContainer/VBoxContainer/HBoxContainer/CloseButton

var _tween: Tween

func _ready():
	visible = false
	close_button.pressed.connect(hide_panel)
	# Allow mouse/touch on panel without rotating moon
	mouse_filter = Control.MOUSE_FILTER_STOP

func show_fact(data: Dictionary):
	title_label.text = data["name"]

	# Clear previous facts
	for child in facts_container.get_children():
		child.queue_free()

	# Add fact labels
	for i in data["facts"].size():
		var fact_label = Label.new()
		fact_label.text = "• " + data["facts"][i]
		fact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		facts_container.add_child(fact_label)

	# Animate in
	visible = true
	modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.3).set_ease(Tween.EASE_OUT)

func hide_panel():
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.2).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func(): visible = false)
