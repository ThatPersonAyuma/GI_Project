extends Node2D
## Lingkungan lava Stage 3. Menyala saat Mitro berubah jadi Slime Krakatau:
## tiap beberapa detik genangan lava muncul di arena, satu di posisi player.

const POOL_SCENE := preload("res://stages/Stage3/lava_pool.tscn")

@export var arena := Rect2(239, 134, 480, 470)
@export var pool_size := 10
@export var per_wave := 3
@export var wave_interval := 6.0
@export var pool_lifetime := 7.0
@export var blocked: Array[Rect2] = [] ## Area gunung/kolam; genangan tidak muncul di sini.

var pools: Array = []
var active := false
var timer := 0.0

func _ready() -> void:
	for i in pool_size:
		var pool: Node = POOL_SCENE.instantiate()
		add_child(pool)
		pools.append(pool)

func activate() -> void:
	active = true
	timer = 0.0

func stop() -> void:
	active = false
	for pool in pools:
		if pool.is_active:
			pool.end()

func active_count() -> int:
	return pools.filter(func(p): return p.is_active).size()

func _physics_process(delta: float) -> void:
	if not active:
		return
	timer -= delta
	if timer <= 0.0:
		timer = wave_interval
		_spawn_wave()

func _spawn_wave() -> void:
	var inner := arena.grow(-40.0)
	for i in per_wave:
		var pool = _free_pool()
		if pool == null:
			return
		var pos := _random_open_point(inner)
		if i == 0 and is_instance_valid(Global.Player):
			pos = Global.Player.global_position
		pool.setup(pos.clamp(inner.position, inner.end), pool_lifetime)

func _random_open_point(area: Rect2) -> Vector2:
	var pos := area.get_center()
	for attempt in 10:
		pos = Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		if not blocked.any(func(r: Rect2): return r.grow(30.0).has_point(pos)):
			break
	return pos

func _free_pool():
	for pool in pools:
		if not pool.is_active:
			return pool
	return null
