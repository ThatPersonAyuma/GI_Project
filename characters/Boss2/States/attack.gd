extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.begin_attack()

func physics_update(delta: float) -> void:
	if boss.advance_attack(delta):
		transition("Evaluate" if boss.player_hp() <= 0 else "Recovery")
