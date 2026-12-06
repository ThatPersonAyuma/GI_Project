extends State

@onready var boss = $"../.."

func physics_update(delta: float) -> void:
	if boss.advance_attack(delta):
		transition("Evaluate")
