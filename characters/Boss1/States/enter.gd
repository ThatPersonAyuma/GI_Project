extends State
@onready var boss := $"../.."

func enter():
	#call_deferred("transition", "Wander")
	print("Transition from enter")

func update(delta: float):
	if (not Global.running_scene):
		transition("Wander")
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
