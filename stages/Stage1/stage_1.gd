extends Node2D

@onready var mc = $MC
@onready var boss = $Boss1

func _ready() -> void:
	Global.running_scene = true
	Dialogic.start("Stage 1")
	Global.play_music(preload("res://assets/audios/stage1.mp3"))
	await Global.mc_loaded

func _physics_process(_delta: float) -> void:
	if (mc==null):
		return

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
