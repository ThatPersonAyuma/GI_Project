extends State

func enter() -> void:
	call_deferred("transition", "Wander")
