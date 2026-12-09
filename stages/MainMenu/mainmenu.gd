
extends CanvasLayer

@onready var audio_slider: HSlider = $ColorRect/CenterContainer/VBoxContainer/HSlider
@onready var overlay: ColorRect = $ColorRect

func _ready() -> void:
	Global.play_music(preload("res://assets/audios/menu.mp3"))

	# Ambil volume dari Global
	audio_slider.value = Global.music_volume * 100.0

	# Overlay settings disembunyikan saat awal
	overlay.visible = false


func _on_start_pressed() -> void:
	# Ganti dengan scene gameplay
	PrestageEvaluator.reset_state()
	Global.stop_music()
	get_tree().change_scene_to_file("res://stages/MainMenu/game_start.tscn")
	


func _on_settings_pressed() -> void:
	overlay.visible = true


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_back_pressed() -> void:
	overlay.visible = false


func _on_h_slider_drag_ended(value_changed: bool) -> void:
	if not value_changed:
		return

	Global.set_music_volume(audio_slider.value / 100.0)
