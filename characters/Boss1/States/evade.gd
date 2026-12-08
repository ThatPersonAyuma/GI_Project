extends State

@onready var boss: CharacterBody2D = $"../.."

@export_group("Dash")
@export var dash_speed := 450.0
@export var dash_duration := 1.0

var dash_direction: Vector2 = Vector2.ZERO
var dash_elapsed := 0.0


func enter() -> void:
	dash_elapsed = 0.0

	# Hitung arah dari posisi boss menuju posisi pemain
	dash_direction = boss.global_position.direction_to(Global.Player.global_position)

	if dash_direction == Vector2.ZERO:
		dash_direction = Vector2.RIGHT

	boss.anim_player.play(Global.ANIM_NAMES.DASH)
	boss.can_be_hurt = false


func physics_update(delta: float) -> void:
	dash_elapsed += delta
	if dash_elapsed >= dash_duration:
		boss.velocity = Vector2.ZERO
		transition("Wander")
		return

	boss.velocity = dash_direction * dash_speed
	boss.move_and_slide()


func exit() -> void:
	boss.velocity = Vector2.ZERO
	boss.can_be_hurt = true
