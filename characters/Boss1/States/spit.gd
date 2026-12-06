extends State
@onready var boss := $"../.."

var is_player_in:=false
var idx = -1

func _ready() -> void:
	idx = Global.get_idx("Spit")

func enter():
	if (not is_player_in):
		print("transition to chase")
		boss.chase_trans_name = "Spit"
		boss.chasing = true
		boss.chase_trans_id=idx
		call_deferred("transition", "Chase")
		return
	boss.anim_player.play(Global.ANIM_NAMES.SPIT)
	await boss.anim_player.animation_finished
	if get_parent().current_state != self:
		return
	transition("Wander")

func update(delta: float):
	pass
	
func physics_update(delta: float):
	pass
	
func exit():
	pass


func _on_range_area_body_entered(body: Node2D) -> void:
	pass # Replace with function body.


func _on_range_area_body_exited(body: Node2D) -> void:
	pass # Replace with function body.
