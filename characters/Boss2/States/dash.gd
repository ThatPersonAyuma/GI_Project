extends State

@onready var boss = $"../.."
@onready var effect: Sprite2D = $"../../DashEffect"
var direction := Vector2.ZERO
var elapsed := 0.0

func enter() -> void:
	elapsed = 0.0
	boss.velocity = Vector2.ZERO
	boss.dash_ready_round = boss.updates + 2
	direction = boss.global_position.direction_to(boss.target.global_position)
	effect.rotation = direction.angle()
	effect.frame = 0
	effect.show()

func physics_update(delta: float) -> void:
	boss.observe_player(delta)
	elapsed += delta
	if elapsed >= boss.DASH_WARNING + boss.DASH_DURATION:
		transition(boss.attack_state_name())
	elif elapsed >= boss.DASH_WARNING:
		if effect.frame == 0:
			effect.frame = 1
		boss.velocity = direction * boss.DASH_SPEED
		boss.move_and_slide()

func exit() -> void:
	boss.velocity = Vector2.ZERO
	effect.hide()
