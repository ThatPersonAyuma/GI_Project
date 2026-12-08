extends Node2D

@onready var mc = $MC
@onready var boss = $Boss1

func _ready() -> void:
	Global.running_scene = true
	Dialogic.start("Stage 1")
	Global.play_music(preload("res://assets/audios/stage1.mp3"))
	await Dialogic.timeline_ended
	await Global.mc_loaded
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Dialogic.current_timeline != null:
		return
	if event.is_action_pressed("pause"):
		Global.pause()
func _physics_process(_delta: float) -> void:
	if (mc==null):
		return

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
