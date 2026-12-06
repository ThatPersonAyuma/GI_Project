extends Area2D
## Genangan lava (environment fase 2): penanda dulu, lalu membakar player yang berdiri di atasnya.

signal finished

@export var warn_time := 1.2
@export var burn_damage := 4
@export var burn_tick := 0.5
@export var fade_time := 0.5

@onready var warning: Sprite2D = $Warning
@onready var lava: Sprite2D = $Lava
@onready var flames: Array = $Flames.get_children()

var is_active := false
var t := 0.0
var lifetime := 6.0
var tick_timer := 0.0

func _ready() -> void:
	end()

func setup(pos: Vector2, life: float) -> void:
	global_position = pos
	lifetime = life
	t = 0.0
	tick_timer = 0.0
	is_active = true
	visible = true
	warning.visible = true
	lava.visible = false
	$Flames.visible = false
	set_physics_process(true)

func is_burning() -> bool:
	return is_active and t >= warn_time

func _physics_process(delta: float) -> void:
	t += delta
	if t < warn_time:
		warning.modulate.a = 0.3 + 0.35 * absf(sin(t * 8.0))
		return
	if not lava.visible:
		warning.visible = false
		lava.visible = true
		$Flames.visible = true
	var left := warn_time + lifetime - t
	modulate.a = clampf(left / fade_time, 0.0, 1.0)
	for i in flames.size():
		flames[i].frame = int(t * 10.0 + i * 3) % flames[i].hframes
	tick_timer -= delta
	if tick_timer <= 0.0 and is_instance_valid(Global.Player) and overlaps_body(Global.Player):
		Global.Player.take_damage(burn_damage)
		tick_timer = burn_tick
	if left <= 0.0:
		end()

func end() -> void:
	is_active = false
	visible = false
	modulate.a = 1.0
	set_physics_process(false)
	finished.emit()
