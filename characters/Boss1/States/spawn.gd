extends State

enum SpawnType { BLUE_SLIME, BOMBER, RANDOM }

@onready var boss := $"../.."
@onready var slime_blueprint: PackedScene = preload("res://stages/Mobs/blue_slime.tscn")
@onready var spawn_bomb: PackedScene = preload("res://stages/Stage1/bomber.tscn")

@export_group("Spawn Condition")
@export var spawn_mode: SpawnType = SpawnType.RANDOM
@export_range(0.0, 1.0) var bomber_chance: float = 0.5 # Peluang muncul bomber jika mode RANDOM

@export_group("Pool Configuration")
@export var max_slime_pool: int = 8
@export var slime_count_range := Vector2i(3, 4)

@export var max_bomber_pool: int = 4
@export var bomber_count_range := Vector2i(1, 2) # Jumlah bomber per sekali spawn

@export var spawn_radius: float = 45.0
@export var IN_AREA_WEIGHT = 1
var slime_pool: Array = []
var bomber_pool: Array = []
var idx: int = -1
var is_player_in = false
func _ready() -> void:
	idx = Global.get_idx("Spawn")
	var root_node := get_tree().current_scene

	# Inisialisasi Pool Blue Slime
	for i in range(max_slime_pool):
		var slime = slime_blueprint.instantiate()
		slime_pool.append(slime)
		slime.finished.connect(_update_transition_availability)
		slime.tree_exiting.connect(_on_pool_item_freed)
		root_node.add_child.call_deferred(slime)

	# Inisialisasi Pool Bomber
	for i in range(max_bomber_pool):
		var bomber = spawn_bomb.instantiate()
		bomber_pool.append(bomber)
		bomber.finished.connect(_update_transition_availability)
		bomber.tree_exiting.connect(_on_pool_item_freed)
		root_node.add_child.call_deferred(bomber)

func enter() -> void:
	if (not is_player_in):
		print("transition to chase")
		boss.chase_trans_name = "Spawn"
		boss.chasing = true
		boss.chase_trans_id = idx
		call_deferred("transition", "Chase")
		return
	boss.anim_player.play(Global.ANIM_NAMES.SPAWN)
	execute_spawn()
	await boss.anim_player.animation_finished
	if get_parent().current_state != self:
		return
	transition("Wander")

func execute_spawn() -> void:
	var chosen_type := _decide_spawn_type()
	
	if chosen_type == SpawnType.BOMBER:
		var available_bombers := _get_available(bomber_pool)
		_spawn_group(available_bombers, bomber_count_range)
	else:
		var available_slimes := _get_available(slime_pool)
		_spawn_group(available_slimes, slime_count_range)

	_update_transition_availability()

func _decide_spawn_type() -> SpawnType:
	var can_slime := _can_spawn_slime()
	var can_bomber := _can_spawn_bomber()

	# Jika salah satu pool penuh, otomatis pilih yang masih tersedia
	if can_slime and not can_bomber:
		return SpawnType.BLUE_SLIME
	if can_bomber and not can_slime:
		return SpawnType.BOMBER

	# Ikuti kondisi spawn_mode yang ditentukan
	match spawn_mode:
		SpawnType.BLUE_SLIME:
			return SpawnType.BLUE_SLIME
		SpawnType.BOMBER:
			return SpawnType.BOMBER
		SpawnType.RANDOM:
			return SpawnType.BOMBER if randf() < bomber_chance else SpawnType.BLUE_SLIME

	return SpawnType.BLUE_SLIME

func _spawn_group(available_units: Array, count_range: Vector2i) -> void:
	if available_units.is_empty():
		return

	var desired_count := randi_range(count_range.x, count_range.y)
	var actual_count := mini(desired_count, available_units.size())

	var base_angle := randf() * TAU
	for i in range(actual_count):
		var angle := base_angle + (TAU / actual_count) * i
		var offset := Vector2.from_angle(angle) * spawn_radius
		available_units[i].setup(boss.global_position + offset)

func update(delta: float) -> void:
	pass

func physics_update(delta: float) -> void:
	pass

func exit() -> void:
	_update_transition_availability()

# --- Helper Functions untuk Pool & Tracking ---

func _get_available(pool: Array) -> Array:
	var available := []
	for item in pool:
		if is_instance_valid(item) and not item.is_active:
			available.append(item)
	return available

func _can_spawn_slime() -> bool:
	return _get_available(slime_pool).size() >= slime_count_range.x

func _can_spawn_bomber() -> bool:
	return _get_available(bomber_pool).size() >= bomber_count_range.x

func _update_transition_availability() -> void:
	if idx == -1:
		return
	
	# Cek ketersediaan sesuai mode yang sedang aktif
	var is_available := false
	match spawn_mode:
		SpawnType.BLUE_SLIME:
			is_available = _can_spawn_slime()
		SpawnType.BOMBER:
			is_available = _can_spawn_bomber()
		SpawnType.RANDOM:
			is_available = _can_spawn_slime() or _can_spawn_bomber()

	boss.CAN_TRANSTITION_TO[idx] = is_available  

func _on_pool_item_freed() -> void:
	slime_pool = slime_pool.filter(func(s): return is_instance_valid(s))
	bomber_pool = bomber_pool.filter(func(b): return is_instance_valid(b))
	
func _on_range_area_body_entered(body: Node2D) -> void:
	if (body==Global.Player):
		print("Player range in ",boss.chasing,"id : ",boss.chase_trans_id, boss.chase_trans_id==idx)
		is_player_in = true
		boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		#boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		if (boss.chasing and boss.chase_trans_id==idx):
			print("Emit")
			Global.CHASING.emit(idx)

func _on_range_area_body_exited(body: Node2D) -> void:
	if (body==Global.Player):
		is_player_in = false
		boss.STATE_WEIGHT[idx] -= IN_AREA_WEIGHT
