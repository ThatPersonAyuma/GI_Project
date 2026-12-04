extends State
@onready var boss := $"../.."

func enter():
	boss.anim_player.play()

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
