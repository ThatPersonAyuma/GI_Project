extends State
@onready var boss := $"../.."

func enter():
	boss.anim_player.play(Global.ANIM_NAMES.EVADE)
	await boss.anim_player.animation_finished
	transition("Wander")

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
