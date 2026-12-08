extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.hide_attack_markers()
	if boss.boss_hp > 0 or boss.player_hp() <= 0:
		return
	Global.stop_music(1)
	get_tree().change_scene_to_file.call_deferred("res://stages/transition/transition_3.tscn")
