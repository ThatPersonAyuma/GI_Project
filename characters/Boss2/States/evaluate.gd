extends State

@onready var boss = $"../.."

func enter() -> void:
	var terminal: bool = boss.player_hp() <= 0 or boss.boss_hp <= 0
	boss.evaluate_round(terminal)
	call_deferred("transition", "Exit" if terminal else "Wander")
