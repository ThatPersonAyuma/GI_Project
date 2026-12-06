extends State
@onready var boss := $"../.."
var is_player_in:=false
var idx = -1

func _ready() -> void:
	idx = Global.get_idx("Jump")

func enter():
	if (not is_player_in):
		print("transition to chase, idx: ", idx)
		boss.chase_trans_name = "Jump"
		boss.chasing = true
		boss.chase_trans_id = idx
		call_deferred("transition", "Chase")
		return
	boss.anim_player.play(Global.ANIM_NAMES.JUMP)
	await boss.anim_player.animation_finished
	if get_parent().current_state != self:
		return
	transition("Wander")

func teleport():
	#var target_pos = Global.aim_smart(boss)
	#boss.global_position = target_pos
	var target_pos = Global.aim_smart(boss)

	if target_pos == null:
		return

	print("===== TELEPORT =====")
	print("Stage Global: ", boss.get_parent().global_position)
	print("Player Global: ", Global.Player.global_position)
	print("Target Global: ", target_pos)
	print("Boss Before: ", boss.global_position)

	boss.global_position = target_pos

	print("Boss After: ", boss.global_position)

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass

func _on_range_area_body_entered(body: Node2D) -> void:
	if (body==Global.Player):
		print("Player range in ",boss.chasing,"id : ",boss.chase_trans_id, boss.chase_trans_id==idx)
		is_player_in = true
		#boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		if (boss.chasing and boss.chase_trans_id==idx):
			print("Emit")
			Global.CHASING.emit(idx)

func _on_range_area_body_exited(body: Node2D) -> void:
	if (body==Global.Player):
		is_player_in = false
