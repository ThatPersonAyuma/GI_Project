extends State

@onready var boss := $"../.."
@onready var boss_sprite: AnimatedSprite2D = $"../../AnimatedSprite2D"

@export var camera_transition_duration := 1.0
@export var boss_fade_duration := 1.5

var camera: Camera2D
var original_camera_position: Vector2


func enter() -> void:
	print("Exit")
	# Escape untuk Boss 1 & 2 dan defeated pada Boss 3
	run_cutscene()


func update(delta: float) -> void:
	pass


func physics_update(delta: float) -> void:
	pass


func exit() -> void:
	pass


func run_cutscene() -> void:
	Global.Player.can_move = false
	await preparation()
	
	# Jalankan Dialogic
	Dialogic.start("poststage1")

	# Tunggu sampai dialog selesai
	await Dialogic.timeline_ended

	# Fade out boss
	await fade_boss()

	# Pindah ke stage berikutnya
	play_next_stage()


func preparation() -> void:
	camera = Global.Player.camera

	# Simpan posisi kamera awal jika diperlukan
	original_camera_position = camera.global_position

	# Ambil alih posisi kamera dari player ke boss
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		camera,
		"global_position",
		boss.global_position,
		camera_transition_duration
	)

	await tween.finished


func fade_boss() -> void:
	var tween := get_tree().create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		boss_sprite,
		"modulate:a",
		0.0,
		boss_fade_duration
	)

	await tween.finished

func play_next_stage() -> void:
	# Sesuaikan dengan sistem pergantian stage milikmu
	Global.stop_music(1)
	get_tree().change_scene_to_file("res://stages/transition/transition_2.tscn")
