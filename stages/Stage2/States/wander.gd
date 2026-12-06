extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.begin_round()
	# The FSM assigns current_state after enter() returns.
	call_deferred("transition", "Hentakan" if boss.action % 2 == 1 else "BatuJatuh")
