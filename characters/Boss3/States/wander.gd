extends State
## Mitro berjalan menjaga jarak dari player (steering), lalu memilih serangan setelah jeda.

@onready var boss = $"../.."
var think := 0.0

func enter() -> void:
	boss.current_move_label = "Mengintai"
	think = 0.05 if boss.first_strike_pending else randf_range(boss.think_delay.x, boss.think_delay.y)
	boss.first_strike_pending = false

func physics_update(delta: float) -> void:
	if boss.phase_change_pending:
		transition("PhaseChange")
		return
	boss.wander_move(delta)
	think -= delta
	if think > 0.0:
		return
	var next: String = boss.decide_next()
	if next.is_empty():
		think = 0.4
	else:
		transition(next)

func exit() -> void:
	boss.stop_moving()
