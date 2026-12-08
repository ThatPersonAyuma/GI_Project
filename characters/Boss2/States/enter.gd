extends State

func physics_update(_delta: float) -> void:
	if (not Global.running_scene):
		transition("Wander")
