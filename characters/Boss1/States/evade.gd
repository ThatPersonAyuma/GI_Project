extends State

@onready var boss: CharacterBody2D = $"../.."

@export_group("Dash")
@export var dash_speed := 450.0
@export var dash_duration := 0.35

var dash_direction: Vector2 = Vector2.ZERO
var dash_elapsed := 0.0


func enter():
	dash_elapsed = 0.0

	# Tentukan arah dash menjauhi player
	dash_direction = (
		boss.global_position - Global.Player.global_position
	).normalized()

	if dash_direction == Vector2.ZERO:
		dash_direction = Vector2.RIGHT

	boss.anim_player.play(Global.ANIM_NAMES.DASH)
	boss.can_be_hurt = false


func physics_update(delta: float):
	if dash_elapsed >= dash_duration:
		boss.velocity = Vector2.ZERO
		transition("Wander")
		return

	dash_elapsed += delta

	boss.velocity = dash_direction * dash_speed
	boss.move_and_slide()


func update(delta: float):
	pass


func exit():
	boss.velocity = Vector2.ZERO
	boss.can_be_hurt = true
