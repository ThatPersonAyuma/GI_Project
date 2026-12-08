extends CanvasLayer

@onready var audio_slider: HSlider = $ColorRect/CenterContainer/VBoxContainer/HSlider
@onready var code_input: LineEdit = $ColorRect/CenterContainer2/VBoxContainer/LineEdit
@onready var popup = $ColorRect/CenterContainer2
@onready var cc_status = $ColorRect/CenterContainer2/VBoxContainer/CheatCodeStatus

func _ready() -> void:
	audio_slider.value = Global.music_volume * 100
	popup.hide()


func _on_h_slider_drag_ended(value_changed: bool) -> void:
	if not value_changed:
		return

	Global.set_music_volume(audio_slider.value / 100.0)


func _on_submit_pressed() -> void:
	var cheat_code = code_input.text.strip_edges().to_upper()

	if not (Global.Player is CharacterBody2D):
		show_cheat_status("Player tidak ditemukan!", Color.RED)
		return

	match cheat_code:
		"KEKEBALAN_TUBUH":
			Global.Player.MAX_HEALTH = 999999
			show_cheat_status("Cheat berhasil diaktifkan!", Color.GREEN)

		"DAMAGE_GACOR":
			Global.Player.MELEE_DAMAGE = 99999
			show_cheat_status("Cheat berhasil diaktifkan!", Color.GREEN)

		_:
			show_cheat_status("Cheat code tidak valid!", Color.RED)

	code_input.clear()


func show_cheat_status(message: String, color: Color) -> void:
	cc_status.text = message
	cc_status.add_theme_color_override("font_color", color)
	cc_status.show()


func _on_exit_pressed() -> void:
	get_tree().change_scene_to_file("res://stages/MainMenu/mainmenu.tscn")


func _on_cheat_code_pressed() -> void:
	popup.show()


func _on_kembali_pressed() -> void:
	popup.hide()
	$ColorRect/CenterContainer2/VBoxContainer/CheatCodeStatus.hide()
	
func open():
	show()
	get_tree().paused = true

func close():
	get_tree().paused = false
	hide()


func _on_lanjut_pressed() -> void:
	close()
