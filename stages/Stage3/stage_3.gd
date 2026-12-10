extends Node2D
## Stage 3: Mitro memanggil antek, lalu berubah jadi Slime Krakatau dan menyalakan lava di arena.

@onready var mc = $MC
@onready var boss = $Boss3
@onready var lava_field = $LavaField
#@export var camera: Camera2D

var finished := false

func _ready() -> void:
	Global.running_scene = true
	Dialogic.start("Stage 3")
	Global.play_music(preload("res://assets/audios/stage3.mp3"))
	lava_field.blocked = $GuaLava.obstacles
	boss.transformed.connect(_on_boss_transformed)
	await Dialogic.timeline_ended
	await Global.mc_loaded
	#get_viewport().size_changed.connect(_fit_camera)
	#_fit_camera()
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Dialogic.current_timeline != null:
		return

	if event.is_action_pressed("pause"):
		Global.pause()
func _fit_camera() -> void:
	var viewport_size := get_viewport_rect().size
	#camera.zoom = Vector2.ONE * minf(viewport_size.x / 960.0, viewport_size.y / 700.0)

func _on_boss_transformed() -> void:
	lava_field.activate()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()

func _physics_process(_delta: float) -> void:
	if finished or (mc.health > 0 and boss.health > 0):
		return
	finished = true
	mc.can_move = false
	mc.can_take_damage = false
	lava_field.stop()
	if boss.health > 0:
		boss.process_mode = Node.PROCESS_MODE_DISABLED
