extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.hide_attack_markers()
	get_tree().change_scene_to_file("res://stages/transition/transition_3.tscn")
