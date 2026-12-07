extends Control

signal exit_requested

const SAVE_PATH = "user://rocket_dodger_scores.cfg"
const EXIT_RECT = Rect2(1700, 24, 192, 72)

const SCREEN_WIDTH = 1920.0
const SCREEN_HEIGHT = 1080.0

# Rocket settings
const ROCKET_X = 360.0
const ROCKET_SIZE = 20.0
const GRAVITY = 850.0
const THRUST = 1800.0
const MAX_SPEED = 450.0

# Asteroid settings
const ASTEROID_WIDTH = 100.0
const GAP_SIZE = 300.0
const ASTEROID_SPEED = 400.0
const SPAWN_INTERVAL = 2.2

# Game states
enum GameState { READY, PLAYING, GAME_OVER }

var game_state = GameState.READY

# Rocket variables
var rocket_position = Vector2(ROCKET_X, 360.0)
var rocket_velocity = 0.0
var is_thrusting = false

# Nonnegative input sources are touch indices.
const NO_INPUT = -1
const MOUSE_INPUT = -2
const KEYBOARD_INPUT = -3

var thrust_source := NO_INPUT
var playfield_scale := 1.0
var playfield_offset := Vector2.ZERO

# Asteroid variables
var asteroids: Array[Dictionary] = []
var spawn_timer = 0.0

# Score
var score = 0
var best_score = 0

# Background stars
var stars: Array[Vector2] = []

# Colors
const SPACE_COLOR = Color("#080e20")
const STAR_COLOR = Color("#d6e7ff")
const ROCKET_COLOR = Color("#e8e8ed")
const ROCKET_ACCENT = Color("#40d9ff")
const ASTEROID_COLOR = Color("#68758a")
const ASTEROID_DARK = Color("#39475c")
const FLAME_COLOR = Color("#ff9d36")


func _ready():
	resized.connect(_resize_playfield)
	_resize_playfield()

	# Create background stars
	for i in range(65):
		stars.append(Vector2(
			randf_range(0, SCREEN_WIDTH),
			randf_range(0, SCREEN_HEIGHT)
		))

	# Load saved best score
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = config.get_value("scores", "best", 0)

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if event is InputEventKey:
		if event.echo:
			return
		if event.keycode == KEY_ESCAPE and event.pressed:
			_request_exit()
		elif event.keycode == KEY_SPACE:
			_handle_thrust(KEYBOARD_INPUT, event.pressed)
	elif event is InputEventScreenTouch:
		_handle_pointer(event.index, event.position, event.pressed and not event.canceled)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_pointer(MOUSE_INPUT, event.position, event.pressed)


func _handle_pointer(source: int, pointer_position: Vector2, pressed: bool) -> void:
	if pressed:
		if playfield_scale <= 0.0:
			return
		var local_position := (get_global_transform_with_canvas().affine_inverse() * pointer_position - playfield_offset) / playfield_scale
		if EXIT_RECT.has_point(local_position):
			_request_exit()
			return
		if not Rect2(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT).has_point(local_position):
			return
	_handle_thrust(source, pressed)


func _handle_thrust(source: int, pressed: bool) -> void:
	# Only the input that started thrust can release it.
	if pressed and thrust_source == NO_INPUT:
		if game_state != GameState.PLAYING:
			start_game()
		thrust_source = source
		is_thrusting = true
	elif not pressed and thrust_source == source:
		_clear_thrust()
	get_viewport().set_input_as_handled()


func _clear_thrust() -> void:
	thrust_source = NO_INPUT
	is_thrusting = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_thrust()


func _request_exit() -> void:
	_clear_thrust()
	get_viewport().set_input_as_handled()
	if get_tree().current_scene == self:
		get_tree().quit()
	else:
		exit_requested.emit()


func _resize_playfield() -> void:
	# Keep the prototype's coordinates and center the full playfield at any size.
	var playfield_size := Vector2(SCREEN_WIDTH, SCREEN_HEIGHT)
	playfield_scale = minf(size.x / playfield_size.x, size.y / playfield_size.y)
	playfield_offset = (size - playfield_size * playfield_scale) * 0.5
	queue_redraw()


func start_game():
	game_state = GameState.PLAYING

	rocket_position = Vector2(ROCKET_X, 540.0)
	rocket_velocity = 0.0

	asteroids.clear()

	score = 0
	spawn_timer = 0.5

	queue_redraw()


func game_over():
	game_state = GameState.GAME_OVER
	_clear_thrust()
	queue_redraw()

	if score > best_score:
		best_score = score

		# Save best score
		var config = ConfigFile.new()
		config.set_value("scores", "best", best_score)
		config.save(SAVE_PATH)


func spawn_asteroid():
	var gap_y = randf_range(200.0, 880.0)

	asteroids.append({
		"x": SCREEN_WIDTH + 20.0,
		"gap_y": gap_y,
		"scored": false
	})


func _physics_process(delta: float) -> void:
	if game_state != GameState.PLAYING or not is_visible_in_tree():
		return

	# --------------------------------
	# ROCKET MOVEMENT
	# --------------------------------

	rocket_velocity += GRAVITY * delta

	if is_thrusting:
		rocket_velocity -= THRUST * delta

	rocket_velocity = clampf(
		rocket_velocity,
		-MAX_SPEED,
		MAX_SPEED
	)

	rocket_position.y += rocket_velocity * delta

	# Check screen boundaries
	if rocket_position.y < ROCKET_SIZE or rocket_position.y > SCREEN_HEIGHT - ROCKET_SIZE:
		game_over()
		return

	# --------------------------------
	# ASTEROID SPAWNING
	# --------------------------------

	spawn_timer -= delta

	if spawn_timer <= 0.0:
		spawn_asteroid()
		spawn_timer = SPAWN_INTERVAL

	# --------------------------------
	# MOVE ASTEROIDS AND CHECK COLLISIONS
	# --------------------------------

	for i in range(asteroids.size() - 1, -1, -1):

		var asteroid = asteroids[i]

		asteroid["x"] -= ASTEROID_SPEED * delta

		var x = asteroid["x"]
		var gap_y = asteroid["gap_y"]

		# Define the top and bottom asteroid areas
		var top_height = gap_y - GAP_SIZE / 2.0
		var bottom_y = gap_y + GAP_SIZE / 2.0

		var top_rect = Rect2(
			x, 0,
			ASTEROID_WIDTH, top_height
		)

		var bottom_rect = Rect2(
			x, bottom_y,
			ASTEROID_WIDTH,
			SCREEN_HEIGHT - bottom_y
		)

		# Check whether the rocket hits either asteroid
		if circle_hits_rect(rocket_position, ROCKET_SIZE, top_rect) or circle_hits_rect(rocket_position, ROCKET_SIZE, bottom_rect):
			game_over()
			return

		# Award a point when passing an obstacle
		if not asteroid["scored"] and x + ASTEROID_WIDTH < rocket_position.x - ROCKET_SIZE:
			score += 1
			asteroid["scored"] = true

		# Remove asteroids that have left the screen
		if x + ASTEROID_WIDTH < 0:
			asteroids.remove_at(i)

	queue_redraw()


# --------------------------------
# COLLISION DETECTION
# --------------------------------

func circle_hits_rect(circle_pos: Vector2, radius: float, rect: Rect2) -> bool:

	var closest_x = clampf(
		circle_pos.x,
		rect.position.x,
		rect.position.x + rect.size.x
	)

	var closest_y = clampf(
		circle_pos.y,
		rect.position.y,
		rect.position.y + rect.size.y
	)

	var closest_point = Vector2(closest_x, closest_y)

	return circle_pos.distance_to(closest_point) < radius


# --------------------------------
# DRAWING
# --------------------------------

func _draw() -> void:
	if playfield_scale <= 0.0:
		return
	draw_set_transform(playfield_offset, 0.0, Vector2.ONE * playfield_scale)

	# Background
	draw_rect(
		Rect2(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT),
		SPACE_COLOR
	)

	# Stars
	for star in stars:
		draw_rect(
			Rect2(star.x, star.y, 3, 3),
			STAR_COLOR
		)

	# Draw asteroids
	for asteroid in asteroids:

		var x = asteroid["x"]
		var gap_y = asteroid["gap_y"]

		var top_height = gap_y - GAP_SIZE / 2.0
		var bottom_y = gap_y + GAP_SIZE / 2.0

		var top_rect = Rect2(
			x, 0, ASTEROID_WIDTH, top_height
		)

		var bottom_rect = Rect2(
			x, bottom_y,
			ASTEROID_WIDTH,
			SCREEN_HEIGHT - bottom_y
		)

		draw_asteroid(top_rect)
		draw_asteroid(bottom_rect)

	# Draw rocket
	draw_rocket()

	# Draw game interface
	draw_ui()

	# Cover anything drawn outside the playfield with letterbox bars.
	draw_set_transform(Vector2.ZERO)
	var right := size.x - playfield_offset.x
	var bottom := size.y - playfield_offset.y
	draw_rect(Rect2(0, 0, size.x, playfield_offset.y), Color.BLACK)
	draw_rect(Rect2(0, bottom, size.x, playfield_offset.y), Color.BLACK)
	draw_rect(Rect2(0, playfield_offset.y, playfield_offset.x, bottom - playfield_offset.y), Color.BLACK)
	draw_rect(Rect2(right, playfield_offset.y, playfield_offset.x, bottom - playfield_offset.y), Color.BLACK)


func draw_asteroid(rect: Rect2):

	# Main asteroid body
	draw_rect(rect, ASTEROID_COLOR)

	# Dark outline
	draw_rect(rect, ASTEROID_DARK, false, 4.0)

	# Pixel-like asteroid details
	var x = rect.position.x
	var y = rect.position.y
	var w = rect.size.x
	var h = rect.size.y

	if h < 25:
		return

	for i in range(6):
		var detail_x = x + 10 + (i * 13)
		var detail_y = y + 15 + fposmod(i * 37.0, maxf(10.0, h - 25.0))

		if detail_y + 10 < y + h:
			draw_rect(
				Rect2(detail_x, detail_y, 9, 9),
				ASTEROID_DARK
			)

	# Lighter surface pixels
	draw_rect(
		Rect2(x + 18, y + 30, 12, 7),
		Color("#8997a9")
	)


func draw_rocket():

	var p = rocket_position

	# Rocket flame when thrusting
	if is_thrusting:
		var flame = PackedVector2Array([
			Vector2(p.x - 12, p.y - 7),
			Vector2(p.x - 32, p.y),
			Vector2(p.x - 12, p.y + 7)
		])

		draw_colored_polygon(flame, FLAME_COLOR)

		draw_rect(
			Rect2(p.x - 16, p.y - 3, 10, 6),
			Color("#ffe66d")
		)

	# Rocket main body
	var body = PackedVector2Array([
		Vector2(p.x + 20, p.y),
		Vector2(p.x - 10, p.y - 11),
		Vector2(p.x - 15, p.y),
		Vector2(p.x - 10, p.y + 11)
	])

	draw_colored_polygon(body, ROCKET_COLOR)

	# Rocket nose
	draw_rect(
		Rect2(p.x + 9, p.y - 4, 7, 8),
		ROCKET_ACCENT
	)

	# Rocket window
	draw_rect(
		Rect2(p.x - 5, p.y - 5, 8, 8),
		Color("#2784c9")
	)

	# Rocket wing
	var wing = PackedVector2Array([
		Vector2(p.x - 10, p.y + 5),
		Vector2(p.x - 21, p.y + 14),
		Vector2(p.x + 1, p.y + 9)
	])

	draw_colored_polygon(wing, Color("#aeb9c9"))


func draw_ui():

	var font = ThemeDB.fallback_font
	draw_rect(EXIT_RECT, ASTEROID_DARK)
	draw_string(font, EXIT_RECT.position + Vector2(0, 48), "Exit", HORIZONTAL_ALIGNMENT_CENTER, EXIT_RECT.size.x, 34, Color.WHITE)

	if game_state == GameState.READY:

		draw_string(
			font,
			Vector2(0, 180),
			"ROCKET DODGER",
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			68,
			Color.WHITE
		)

		draw_string(
			font,
			Vector2(0, 245),
			"FLY THROUGH THE ASTEROIDS",
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			34,
			ROCKET_ACCENT
		)

		draw_string(
			font,
			Vector2(0, 530),
			"HOLD TO THRUST",
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			40,
			Color.WHITE
		)

		draw_string(
			font,
			Vector2(0, 585),
			"RELEASE TO FALL",
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			34,
			STAR_COLOR
		)

	elif game_state == GameState.PLAYING:

		draw_string(
			font,
			Vector2(0, 65),
			"SCORE: " + str(score),
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			40,
			Color.WHITE
		)

	elif game_state == GameState.GAME_OVER:

		draw_string(
			font,
			Vector2(0, 245),
			"GAME OVER",
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			64,
			Color("#ff5555")
		)

		draw_string(
			font,
			Vector2(0, 310),
			"SCORE: " + str(score),
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			42,
			Color.WHITE
		)

		draw_string(
			font,
			Vector2(0, 365),
			"BEST: " + str(best_score),
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			36,
			ROCKET_ACCENT
		)

		draw_string(
			font,
			Vector2(0, 450),
			"PRESS TO PLAY AGAIN",
			HORIZONTAL_ALIGNMENT_CENTER,
			SCREEN_WIDTH,
			40,
			Color.WHITE
		)
