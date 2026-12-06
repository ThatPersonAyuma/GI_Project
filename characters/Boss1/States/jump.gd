extends State
@onready var boss := $"../.."
var is_player_in:=false
var idx = -1

func _ready() -> void:
	idx = Global.get_idx("Jump")

func enter():
	if (not is_player_in):
		print("transition to chase")
		boss.chase_trans_name = "Jump"
		boss.chasing = true
		boss.chase_trans_id=idx
		call_deferred("transition", "Chase")
		return
	boss.anim_player.play(Global.ANIM_NAMES.JUMP)
	await boss.anim_player.animation_finished
	transition("Wander")

func teleport():
	var target_pos = Global.aim_smart(boss)
	boss.global_position = target_pos

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass


func _on_melee_area_body_entered(body: Node2D) -> void:
	if (body==Global.Player):
		print("Player in ",boss.chasing, boss.chase_trans_id==idx)
		is_player_in = true
		#boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		if (boss.chasing and boss.chase_trans_id==idx):
			print("Emit")
			Global.CHASING.emit(idx)
	
func _on_melee_area_body_exited(body: Node2D) -> void:
	if (body==Global.Player):
		is_player_in = false
		#boss.STATE_WEIGHT[idx] -= IN_AREA_WEIGHT
