extends State

func enter() -> void:
	#call_deferred("transition", "Wander")
	pass
func update(delta: float):
	if (not Global.running_scene):
		transition("Wander")
