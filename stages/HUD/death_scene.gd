extends CanvasLayer

@onready var game_over_image: TextureRect = $TextureRect
@onready var center_container: CenterContainer = $CenterContainer
@export var image_fade_duration := 1.5


func _ready() -> void:
	# Pastikan UI Game Over tetap berjalan & bisa diklik walau game sedang di-pause
	process_mode = Node.PROCESS_MODE_ALWAYS

	Global.stop_music()
	Global.play_sfx(preload("res://assets/audios/YouDied.mp3"))

	game_over_image.visible = true
	game_over_image.modulate.a = 0.0

	center_container.visible = true
	center_container.modulate.a = 0.0

	play_game_over_transition()


func play_game_over_transition() -> void:
	# 1. Fade in Game Over Image
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(game_over_image, "modulate:a", 1.0, image_fade_duration)
	await tween.finished

	# 2. Fade in CenterContainer (Tombol)
	var button_tween := create_tween()
	button_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	button_tween.set_trans(Tween.TRANS_SINE)
	button_tween.set_ease(Tween.EASE_OUT)
	button_tween.tween_property(center_container, "modulate:a", 1.0, image_fade_duration)
	await button_tween.finished


func _on_main_menu_pressed() -> void:
	# Jangan lupa unpause sebelum pindah scene agar scene Main Menu tidak ikut ter-pause
	get_tree().paused = false
	Global.go_to("res://stages/MainMenu/mainmenu.tscn")
