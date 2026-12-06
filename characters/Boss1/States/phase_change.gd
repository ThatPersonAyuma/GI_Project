extends State
@onready var boss := $"../.."

func enter():
	if boss.boss_phase==2:
		boss.CAN_TRANSTITION_TO[Global.get_idx("Jump")] = true
	elif boss.boss_phase == 3:
		boss.CAN_TRANSTITION_TO[Global.get_idx("Spit")] = true
		boss.CAN_TRANSTITION_TO[Global.get_idx("Spawn")] = true
	transition("Wander")

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
