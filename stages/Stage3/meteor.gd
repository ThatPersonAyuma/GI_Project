extends Node2D
## Satu meteor: penanda merah membesar, batu api jatuh, lalu ledakan. Dipakai ulang lewat pool.

const WARN_TIME := 0.9
const FALL_TIME := 0.25
const BURST_TIME := 0.35
const FALL_HEIGHT := 170.0

@export var radius := 28.0

@onready var warning: Sprite2D = $Warning
@onready var rock: Sprite2D = $Rock
@onready var burst: Sprite2D = $Burst

var is_active := false
var t := 0.0
var damage := 0
var hit_done := false

func _ready() -> void:
	end()

## Lama satu meteor dari penanda sampai ledakan selesai (tanpa jeda awal).
func total_time() -> float:
	return WARN_TIME + FALL_TIME + BURST_TIME

func launch(pos: Vector2, start_delay: float, dmg: int) -> void:
	global_position = pos
	t = -start_delay
	damage = dmg
	hit_done = false
	is_active = true
	visible = true
	warning.visible = false
	rock.visible = false
	burst.visible = false
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	t += delta
	if t < 0.0:
		return
	if t < WARN_TIME:
		var k := t / WARN_TIME
		warning.visible = true
		warning.scale = Vector2.ONE * (radius * 2.0 / warning.texture.get_width()) * lerpf(0.35, 1.0, k)
		warning.modulate.a = lerpf(0.3, 0.8, k)
	elif t < WARN_TIME + FALL_TIME:
		var k := (t - WARN_TIME) / FALL_TIME
		rock.visible = true
		rock.position = Vector2(0.0, -FALL_HEIGHT * (1.0 - k))
		rock.frame = int(t * 12.0) % rock.hframes
	elif not hit_done:
		hit_done = true
		rock.visible = false
		warning.visible = false
		burst.visible = true
		_impact()
	if hit_done:
		burst.frame = mini(int((t - WARN_TIME - FALL_TIME) / BURST_TIME * burst.hframes), burst.hframes - 1)
	if t >= total_time():
		end()

func _impact() -> void:
	if is_instance_valid(Global.Player) and Global.Player.global_position.distance_to(global_position) <= radius + 6.0:
		Global.Player.take_damage(damage)

func end() -> void:
	is_active = false
	visible = false
	set_physics_process(false)
