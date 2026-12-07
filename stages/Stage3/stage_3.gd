extends Node2D
## Stage 3: Mitro memanggil antek, lalu berubah jadi Slime Krakatau dan menyalakan lava di arena.

@onready var mc = $MC
@onready var boss = $Boss3
@onready var lava_field = $LavaField
@onready var camera: Camera2D = $Camera2D
@onready var boss_name: Label = $StageHUD/Layout/BossStatus/BossName
@onready var boss_hp_bar: ProgressBar = $StageHUD/Layout/BossStatus/BossHP
@onready var attack_label: Label = $StageHUD/Layout/BossStatus/Attack
@onready var status_label: Label = $StageHUD/Layout/BossStatus/Status
@onready var result_label: Label = $StageHUD/Layout/Result

var finished := false

func _ready() -> void:
	boss_hp_bar.max_value = boss.MAX_HEALTH
	boss_hp_bar.value = boss.health
	lava_field.blocked = $GuaLava.obstacles
	boss.transformed.connect(_on_boss_transformed)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

func _fit_camera() -> void:
	var viewport_size := get_viewport_rect().size
	camera.zoom = Vector2.ONE * minf(viewport_size.x / 960.0, viewport_size.y / 700.0)

func _on_boss_transformed() -> void:
	boss_name.text = "Slime Krakatau"
	lava_field.activate()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()

func _physics_process(_delta: float) -> void:
	boss_hp_bar.value = boss.health
	attack_label.text = boss.current_move_label
	status_label.text = "Fase %d  |  Antek aktif %d" % [boss.phase, get_tree().get_nodes_in_group("mobs").size()]
	if finished or (mc.health > 0 and boss.health > 0):
		return
	finished = true
	result_label.text = "MITRO KALAH" if boss.health <= 0 else "PEMAIN KALAH"
	result_label.show()
	mc.can_move = false
	mc.can_take_damage = false
	lava_field.stop()
	if boss.health > 0:
		boss.process_mode = Node.PROCESS_MODE_DISABLED
