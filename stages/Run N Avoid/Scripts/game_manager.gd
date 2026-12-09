extends Node

enum GameState { PLAYING, WIN, LOSE }

@export var player_speed: float = 220.0
@export var demon_speed: float = 100.0
@export var survive_time: float = 45.0
@export var visible_time: float = 2.5
@export var hidden_time: float = 4.0
@export var catch_distance: float = 90.0
@export var arena_size: Vector2 = Vector2(640.0, 360.0)

@onready var player: CharacterBody2D = $"../Gilang MC"
@onready var camera: Camera2D = $"../Camera2D"
@onready var demon: CharacterBody2D = $"../Demon"
@onready var warning_label: Label = $"../CanvasLayer/WarningLabel"
@onready var timer_label: Label = $"../CanvasLayer/TimerLabel"

var time_left: float
var hide_cycle_left: float
var demon_hidden := false
var game_state: GameState = GameState.PLAYING


func _ready() -> void:
	camera.enabled = true
	camera.global_position = arena_size * 0.5
	camera.make_current()
	time_left = survive_time
	hide_cycle_left = visible_time
	var distance := player.global_position.distance_to(demon.global_position)
	warning_label.text = _warning_text(FuzzyLogic.get_warning(distance))
	timer_label.text = "Survive: %02d" % int(ceil(time_left))


func _physics_process(delta: float) -> void:
	if game_state != GameState.PLAYING:
		return

	time_left = maxf(time_left - delta, 0.0)
	hide_cycle_left -= delta
	if hide_cycle_left <= 0.0:
		demon_hidden = not demon_hidden
		demon.visible = not demon_hidden
		hide_cycle_left = hidden_time if demon_hidden else visible_time

	var player_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if player_input.is_zero_approx():
		var horizontal := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var vertical := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		player_input = Vector2(horizontal, vertical).normalized()
	player.velocity = player_input * player_speed
	player.move_and_slide()
	player.global_position = _clamp_to_arena(player.global_position, 35.0)

	var chase_direction := player.global_position - demon.global_position
	if not chase_direction.is_zero_approx():
		demon.velocity = chase_direction.normalized() * demon_speed
	else:
		demon.velocity = Vector2.ZERO
	demon.move_and_slide()
	demon.global_position = _clamp_to_arena(demon.global_position, 70.0)

	var distance := player.global_position.distance_to(demon.global_position)
	warning_label.text = _warning_text(FuzzyLogic.get_warning(distance))
	timer_label.text = "Survive: %02d" % int(ceil(time_left))

	if distance <= catch_distance:
		_finish_game(GameState.LOSE)
	elif time_left <= 0.0:
		_finish_game(GameState.WIN)


func _warning_text(fuzzy_result: String) -> String:
	match fuzzy_result:
		"HOT":
			return "HOT - VERY CLOSE!"
		"WARM":
			return "WARM - CLOSE"
		"COOL":
			return "COOL - FAR"
		_:
			return "VERY COOL - VERY FAR"


func _clamp_to_arena(world_position: Vector2, margin: float) -> Vector2:
	return Vector2(
		clampf(world_position.x, margin, arena_size.x - margin),
		clampf(world_position.y, margin, arena_size.y - margin)
	)


func _finish_game(result: GameState) -> void:
	if game_state != GameState.PLAYING:
		return
	game_state = result
	player.velocity = Vector2.ZERO
	demon.velocity = Vector2.ZERO
	if result == GameState.WIN:
		warning_label.text = "SAFE - YOU SURVIVED!"
		timer_label.text = "MINIGAME COMPLETE"
		Dialogic.VAR.set_variable("WinRunGame", true)
		PrestageEvaluator.state["kesiapan_mc"]+=2
	else:
		warning_label.text = "CAUGHT!"
		timer_label.text = "TRY AGAIN"
		Dialogic.VAR.set_variable("WinRunGame", false)
	Dialogic.start("minigame_catch")
