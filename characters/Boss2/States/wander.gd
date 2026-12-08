extends State

@onready var boss = $"../.."
var remaining := 0.0
var dash_planned := false

func enter() -> void:
	boss.begin_round()
	boss.hide_attack_markers()
	dash_planned = boss.wants_dash()
	remaining = 0.05 if boss.first_strike_pending else (boss.WANDER_BEFORE_DASH if dash_planned else boss.WANDER_TIME)
	boss.first_strike_pending = false

func physics_update(delta: float) -> void:
	boss.wander(delta)
	remaining -= delta
	if remaining <= 0.0:
		transition("Dash" if dash_planned and boss.wants_dash() else boss.attack_state_name())
