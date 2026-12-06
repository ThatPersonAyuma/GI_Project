extends State

@onready var boss = $"../.."
var remaining := 0.0

func enter() -> void:
	boss.begin_round()
	boss.hide_attack_markers()
	remaining = boss.WANDER_TIME

func physics_update(delta: float) -> void:
	boss.wander(delta)
	remaining -= delta
	if remaining <= 0.0:
		transition(boss.attack_state_name())
