extends State
@onready var boss := $"../.."
var is_player_in:=false
var idx = -1

func _ready() -> void:
	idx = Global.get_idx("Spawn")

func enter():
	if (not is_player_in):
		print("transition to chase")
		boss.chase_trans_name = "Spawn"
		boss.chasing = true
		boss.chase_trans_id=idx
		call_deferred("transition", "Chase")
		return
	boss.anim_player.play(Global.ANIM_NAMES.SPAWN)
	await boss.anim_player.animation_finished
	transition("Wander")

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
