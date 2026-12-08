extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.hide_attack_markers()
	Global.stop_music(1)
	get_tree().change_scene_to_file("res://stages/transition/transition_3.tscn")
