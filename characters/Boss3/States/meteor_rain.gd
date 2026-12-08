extends State
## Hujan meteor berpola. Pola bergiliran (garis, silang, cincin, spiral) supaya bisa dipelajari player.

enum Pattern { LINE, CROSS, RING, SPIRAL }
const PATTERN_LABEL := ["garis", "silang", "cincin", "spiral"]
const METEOR_SCENE := preload("res://stages/Stage3/meteor.tscn")

@export var pool_size := 16
@export var meteor_damage := 18
@onready var boss = $"../.."
var meteors: Array = []
var pattern_index := 0
var t := 0.0
var duration := 0.0

func _ready() -> void:
	var root := get_tree().current_scene
	for i in pool_size:
		var meteor: Node = METEOR_SCENE.instantiate()
		meteors.append(meteor)
		root.add_child.call_deferred(meteor)

func enter() -> void:
	boss.stop_moving()
	var pattern := pattern_index % PATTERN_LABEL.size()
	pattern_index += 1
	boss.current_move_label = "Hujan meteor: %s" % PATTERN_LABEL[pattern]
	var damage := roundi(meteor_damage * boss.meteor_damage_mult)
	duration = 0.0
	for shot in _build(pattern):
		var meteor = _free_meteor()
		if meteor == null:
			break
		meteor.launch(boss.clamp_to_arena(shot[0]), shot[1], damage)
		duration = maxf(duration, shot[1] + meteor.total_time())
	t = 0.0

func physics_update(delta: float) -> void:
	t += delta
	if t >= duration:
		transition("Wander")

## Daftar [posisi, jeda] tiap meteor untuk pola terpilih.
func _build(pattern: int) -> Array:
	var shots: Array = []
	var target: Vector2 = Global.Player.global_position if is_instance_valid(Global.Player) else boss.arena.get_center()
	var dir: Vector2 = boss.global_position.direction_to(target)
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	match pattern:
		Pattern.LINE: # Garis dari arah boss melewati player, jatuh berurutan.
			for i in range(-3, 4):
				shots.append([target + dir * 48.0 * i, (i + 3) * 0.12])
		Pattern.CROSS: # Tanda tambah di player; celah aman di diagonal.
			shots.append([target, 0.0])
			for axis in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				shots.append([target + axis * 52.0, 0.0])
				shots.append([target + axis * 104.0, 0.0])
		Pattern.RING: # Cincin dulu (tetap di tengah), lalu pusat menyusul (keluar).
			for i in 8:
				shots.append([target + Vector2.from_angle(TAU * i / 8.0) * 84.0, 0.0])
			shots.append([target, 0.75])
		Pattern.SPIRAL: # Spiral dari tubuh boss ke luar.
			var start := dir.angle()
			for i in 14:
				var angle := start + i * 0.55
				shots.append([boss.global_position + Vector2.from_angle(angle) * (45.0 + i * 15.0), i * 0.1])
	return shots

func _free_meteor():
	for meteor in meteors:
		if is_instance_valid(meteor) and not meteor.is_active:
			return meteor
	return null
