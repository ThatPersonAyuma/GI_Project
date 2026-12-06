extends State

@onready var boss = $"../.."
var remaining := 0.0

func enter() -> void:
	boss.velocity = Vector2.ZERO
	boss.hide_attack_markers()
	remaining = boss.RECOVERY_TIME

func physics_update(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0 or boss.player_hp() <= 0:
		transition("Evaluate")
