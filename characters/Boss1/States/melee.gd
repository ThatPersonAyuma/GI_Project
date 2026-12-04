extends State
@onready var boss := $"../.."
@onready var melee_area := $"../../MeleeAttack"
@onready var temp := $"../../MeleeAttack/ColorRect"
@export var IN_AREA_WEIGHT = 2
var is_player_in:=false

func enter():
	boss.anim_player.play(Global.ANIM_NAMES.MELEE)
	prepare()
	await boss.anim_player.animation_finished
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
	melee_area.look_at(Global.Player.global_position)
	temp.visible = true

func postpare():
	temp.visible = false


func _on_melee_attack_body_exited(body: Node2D) -> void:
	pass # Replace with function body.

func _on_melee_attack_body_entered(body: Node2D) -> void:
	pass # Replace with function body.


func _on_melee_area_body_entered(body: Node2D) -> void:
	boss.STATE_WEIGHT[Global.get_idx("Melee")] += IN_AREA_WEIGHT


func _on_melee_area_body_exited(body: Node2D) -> void:
	boss.STATE_WEIGHT[Global.get_idx("Melee")] -= IN_AREA_WEIGHT
