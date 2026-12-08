extends State

@onready var boss := $"../.."
@onready var oil_blueprint: PackedScene = preload("res://stages/Stage1/oil.tscn")
@export var IN_AREA_WEIGHT = 3
@export var spit_offset_distance: float = 35.0 # Jarak genangan muncul di depan Boss ke arah Player

var oil_pool: Array = []
var max_oil: int = 0
var is_player_in: bool = false
var idx: int = -1

func _ready() -> void:
	print("Spit transition")
	idx = Global.get_idx("Spit")
	max_oil = Global.BOSS_CONFIG.NUM_OIL

	# Inisialisasi Pool Oil di root/current_scene agar independen dari posisi Boss
	var root_node := get_tree().current_scene
	for i in range(max_oil):
		var oil_instance = oil_blueprint.instantiate()
		oil_pool.append(oil_instance)
		oil_instance.finished.connect(_update_transition_availability)
		oil_instance.tree_exiting.connect(_on_oil_freed)
		root_node.add_child.call_deferred(oil_instance)
	

func enter() -> void:
	if not is_player_in:
		print("transition to chase (Spit)")
		boss.chase_trans_name = "Spit"
		boss.chasing = true
		boss.chase_trans_id = idx
		call_deferred("transition", "Chase")
		return

	boss.anim_player.play(Global.ANIM_NAMES.SPIT)
	spit_oil()
	await boss.anim_player.animation_finished
	if get_parent().current_state != self:
		return
	transition("Wander")

func spit_oil() -> void:
	var available_oil = _get_available_oil()
	if available_oil == null:
		return

	# Letakkan genangan minyak di antara Boss dan arah Player (atau tepat di posisi target)
	var target_pos: Vector2 = Global.aim_smart(boss) 
	#var dir = boss.global_position.direction_to(target_pos)
	#var spawn_pos: Vector2 = boss.global_position + (dir * spit_offset_distance)

	available_oil.setup(target_pos)
	_update_transition_availability()

func update(delta: float) -> void:
	pass

func physics_update(delta: float) -> void:
	pass

func exit() -> void:
	_update_transition_availability()

# --- Helper Functions untuk Pool ---

func _get_available_oil():
	for o in oil_pool:
		if is_instance_valid(o) and not o.is_active:
			return o
	return null

func _update_transition_availability() -> void:
	if idx == -1:
		return
	boss.CAN_TRANSTITION_TO[idx] = (_get_available_oil() != null)

func _on_oil_freed() -> void:
	oil_pool = oil_pool.filter(func(o): return is_instance_valid(o))

# --- Signals Area Jangkauan Spit ---

func _on_range_area_body_entered(body: Node2D) -> void:
	if body == Global.Player:
		is_player_in = true
		boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		if boss.chasing and boss.chase_trans_id == idx:
			Global.CHASING.emit(idx)

func _on_range_area_body_exited(body: Node2D) -> void:
	if body == Global.Player:
		is_player_in = false
		boss.STATE_WEIGHT[idx] -= IN_AREA_WEIGHT
