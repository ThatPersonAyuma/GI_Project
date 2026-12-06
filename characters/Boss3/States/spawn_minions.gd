extends State
## Memanggil antek dari object pool (pola sama dengan state Spawn Boss1).
## Dipakai dua node: SpawnAntek (fase 1: slime + bomber) dan SpawnLava (fase 2: lava slime).

@export var move := 0 ## Indeks Move di boss_3.gd (0 = SPAWN_ANTEK, 2 = SPAWN_LAVA).
@export var minion_scenes: Array[PackedScene] = []
@export var pool_sizes: Array[int] = []
@export var count_ranges: Array[Vector2i] = [] ## Jumlah per jenis tiap kali dipanggil (min, max).
@export var spawn_radius := 60.0
@export var cast_time := 0.9 ## Lama ancang-ancang; antek muncul di tengahnya.

@onready var boss = $"../.."
var pools: Array = [] ## Satu Array per jenis antek.
var timer := 0.0
var spawned := false

func _ready() -> void:
	var root := get_tree().current_scene
	for i in minion_scenes.size():
		var pool: Array = []
		for n in pool_sizes[i]:
			var minion = minion_scenes[i].instantiate()
			minion.finished.connect(_refresh_availability)
			pool.append(minion)
			root.add_child.call_deferred(minion)
		pools.append(pool)

func enter() -> void:
	boss.stop_moving()
	timer = cast_time
	spawned = false
	var base: Vector2 = boss.sprite_base_scale
	var tween := boss.create_tween()
	tween.tween_property(boss.sprite, "scale", Vector2(base.x * 1.15, base.y * 0.85), cast_time * 0.5)
	tween.tween_property(boss.sprite, "scale", base, cast_time * 0.5)

func physics_update(delta: float) -> void:
	timer -= delta
	if not spawned and timer <= cast_time * 0.5:
		spawned = true
		_spawn_wave()
	if timer <= 0.0:
		transition("Wander")

func _spawn_wave() -> void:
	var units: Array = []
	for i in pools.size():
		var free := _available(pools[i])
		var wanted := roundi(randi_range(count_ranges[i].x, count_ranges[i].y) * boss.minion_mult)
		for n in mini(wanted, free.size()):
			units.append(free[n])
	var base_angle := randf() * TAU
	for i in units.size():
		var offset := Vector2.from_angle(base_angle + TAU * i / units.size()) * spawn_radius
		units[i].setup(boss.clamp_to_arena(boss.global_position + offset))
	_refresh_availability()

func _available(pool: Array) -> Array:
	return pool.filter(func(m): return is_instance_valid(m) and not m.is_active)

func _refresh_availability() -> void:
	if not is_instance_valid(boss) or pools.is_empty():
		return
	var enough := false
	for i in pools.size():
		if _available(pools[i]).size() >= count_ranges[i].x:
			enough = true
	boss.can_use[move] = enough
