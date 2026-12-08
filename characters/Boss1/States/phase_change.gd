extends State
@onready var boss := $"../.."

func enter():
	print("HP Boss : ", boss.health)
	if boss.health <= 0:
		transition.call_deferred("Exit")
		return

	if boss.boss_phase >= 2:
		boss.CAN_TRANSTITION_TO_FIXED[Global.get_idx("Jump")] = true
		boss.CAN_TRANSTITION_TO_FIXED[Global.get_idx("Dash")] = true

	if boss.boss_phase >= 3:
		boss.CAN_TRANSTITION_TO_FIXED[Global.get_idx("Spit")] = true
		boss.CAN_TRANSTITION_TO_FIXED[Global.get_idx("Spawn")] = true

	print("Transition: ", boss.CAN_TRANSTITION_TO_FIXED)
	call_deferred("transition", "Wander")

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
