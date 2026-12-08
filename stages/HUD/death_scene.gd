extends CanvasLayer
#@onready var black_bg: ColorRect = $ColorRect
@onready var game_over_image: TextureRect = $TextureRect
#@export var black_fade_duration := 1.0
@export var image_fade_duration := 1.5

func _ready() -> void:
	Global.stop_music()
	Global.play_sfx(preload("res://assets/audios/YouDied.mp3"))
	#black_bg.modulate.a = 0.0
	game_over_image.modulate.a = 0.0

	await play_game_over_transition()


func play_game_over_transition() -> void:
	# 1. Fade layar menjadi hitam
	var tween := create_tween()
	#tween.set_trans(Tween.TRANS_SINE)
	#tween.set_ease(Tween.EASE_IN_OUT)
#
	#tween.tween_property(
		##black_bg,
		#"modulate:a",
		#1.0,
		##black_fade_duration
	#)

	#await tween.finished

	# 2. Fade in Game Over Image
	game_over_image.visible = true

	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		game_over_image,
		"modulate:a",
		1.0,
		image_fade_duration
	)

	await tween.finished
	tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		$CenterContainer,
		"modulate:a",
		1.0,
		image_fade_duration
	)
	await tween.finished

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_main_menu_pressed() -> void:
	Global.go_to("res://stages/MainMenu/mainmenu.tscn")
