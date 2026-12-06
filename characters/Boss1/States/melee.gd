extends State
@onready var boss := $"../.."
@onready var melee_area := $"../../MeleeAttack"
@onready var temp := $"../../MeleeAttack/ColorRect"
@export var IN_AREA_WEIGHT = 2
var is_player_in:=false
var idx = -1

func _ready() -> void:
	idx = Global.get_idx("Melee")

func enter():
	if (not is_player_in):
		print("transition to chase")
		boss.chase_trans_name = "Melee"
		boss.chasing = true
		boss.chase_trans_id = idx
		call_deferred("transition", "Chase")
		return
	boss.anim_player.play(Global.ANIM_NAMES.MELEE)
	prepare()
	await boss.anim_player.animation_finished
	# Pastikan state ini masih aktif sebelum menjalankan postpare & transisi berikutnya
	if get_parent().current_state != self:
		return
	postpare()
	transition("Wander")
	

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass
	
# ini doc
func prepare():
	# ini doc aseli
	# Look to the player
	melee_area.look_at(Global.aim_smart(boss))
	temp.visible = true

func postpare():
	temp.visible = false


func _on_melee_attack_body_exited(body: Node2D) -> void:
	pass # Replace with function body.

func _on_melee_attack_body_entered(body: Node2D) -> void:
	pass # Replace with function body.


func _on_melee_area_body_entered(body: Node2D) -> void:
	if (body==Global.Player):
		print("Player melee area in ",boss.chasing, boss.chase_trans_id==idx)
		is_player_in = true
		#boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		if (boss.chasing and boss.chase_trans_id==idx):
			print("Emit")
			Global.CHASING.emit(idx)
	
func _on_melee_area_body_exited(body: Node2D) -> void:
	if (body==Global.Player):
		is_player_in = false
		#boss.STATE_WEIGHT[idx] -= IN_AREA_WEIGHT
