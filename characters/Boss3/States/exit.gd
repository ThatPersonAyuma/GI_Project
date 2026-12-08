extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.stop_moving()
	boss.can_be_hurt = false
	boss.current_move_label = "Tumbang"
	boss.contact_area.set_deferred("monitoring", false)
	boss.defeated.emit()
	var tween := boss.create_tween()
	tween.tween_property(boss.sprite, "modulate:a", 0.0, 1.2)
	Global.stop_music()
	Dialogic.start("good ending")
	await Dialogic.timeline_ended
	Global.go_to("res://stages/MainMenu/mainmenu.tscn")
