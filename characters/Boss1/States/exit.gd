extends State
@onready var boss := $"../.."

func enter():
	# Escape For Boss 1&2 dan defeated in boss3
	pass

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass

func run_cutscene():
	preparation()
	
func preparation():
	# Take the camera
	var camera 
