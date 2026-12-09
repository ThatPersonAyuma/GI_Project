extends CharacterBody2D

@onready var anim_player = $AnimationPlayer
@onready var anim_sprite = $AnimatedSprite2D
@onready var melee_shape: CollisionShape2D = $MeleeArea/CollisionShape2D
@export var MAX_HEALTH := 100 
@export var camera: Camera2D


var health := 100
var slowed_val = 0 
const SPEED := 150.0
var stage_speed_mult := 1.0
const DASH_SPEED_MULTIPLIER := 2.5
const DASH_DURATION := 0.22
const ARROW_SCENE := preload("res://characters/mc/projectiles/arrow.tscn")
const SHOOT_RELEASE_FRAME := 9
const MELEE_IMPACT_FRAME := 4
var MELEE_DAMAGE := 15
const ENEMY_COLLISION_LAYER := 8
const MAX_ENERGY := 100.0
const ENERGY_REGEN := 26.0
const ATTACK_ENERGY_COST := 15.0
const DASH_ENERGY_COST := 24.0
const HIT_ENERGY_REFUND := 7.0
const SHOOT_CLIPS: Dictionary[Vector2i, String] = {
	Vector2i.UP: "shoot_t",
	Vector2i(1, -1): "shoot_tr",
	Vector2i.RIGHT: "shoot_r",
	Vector2i(1, 1): "shoot_rf",
	Vector2i.DOWN: "shoot_f",
	Vector2i(-1, 1): "shoot_fl",
	Vector2i.LEFT: "shoot_l",
	Vector2i(-1, -1): "shoot_lt",
}
static var slash_hit_audio = preload("res://assets/audios/slicing_flesh.mp3")
static var slash_not_hit_audio = preload("res://assets/audios/slicing.mp3")
static var shoot_audio = preload("res://assets/audios/bow_faster.mp3")
var can_move: bool = true
var can_take_damage := true
var action_playing := false
var arrow_pending := false
var melee_pending := false
var energy := MAX_ENERGY
var shoot_direction := Vector2i.DOWN
var dash_remaining := 0.0
var dash_direction := Vector2.ZERO
enum ACTIONS {NOTHING, MELEE, RANGE, CAST, USEITEM, DASH}
var current_action := ACTIONS.NOTHING
# Key: Object/Node sumber slow (atau String ID), Value: float (misal 0.4 untuk slow 40%)
var active_slows: Dictionary = {}
class KeyAction:
	var name: String
	var action: ACTIONS
	func _init(name: String, action: ACTIONS) -> void:
		self.name = name
		self.action = action

class AnimKeys:
	static var WALK="walk"
	static var IDLE="idle"
	static var RUN="run"

enum SIDE {TOP, RIGHT, LEFT, FRONT}
var current_face := SIDE.FRONT

static var KEY_ACTIONS: Array[KeyAction] = [
	KeyAction.new("melee_attack", ACTIONS.MELEE),
	KeyAction.new("range_attack", ACTIONS.RANGE),
	KeyAction.new("cast_key", ACTIONS.CAST),
	KeyAction.new("dash", ACTIONS.DASH),
	KeyAction.new("use_item_key", ACTIONS.USEITEM),
]

func _ready():
	if float(Global.stage_modifiers.get("mc_speed_mult", 1.0))>1:
		PrestageEvaluator.mc_speed_buff = true
	else:
		PrestageEvaluator.mc_speed_buff = false
	stage_speed_mult = clampf(float(Global.stage_modifiers.get("mc_speed_mult", 1.0)), 0.5, 1.5)
	Global.Player = self
	anim_sprite.frame_changed.connect(_on_sprite_frame_changed)
	print("player position: ", global_position)
	health = MAX_HEALTH
	Global.mc_loaded.emit()

func _physics_process(delta: float) -> void:
	dash_remaining = maxf(0.0, dash_remaining - delta)
	if health <= 0:
		return
	if action_playing:
		_check_melee_hit()
		return
	if not can_move or Global.running_scene:
		return
	if dash_remaining <= 0.0:
		energy = minf(MAX_ENERGY, energy + ENERGY_REGEN * delta)
		Global.mc_energy_change.emit(energy)

	var aim_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dash_remaining <= 0.0 and aim_input != Vector2.ZERO:
		var aim_angle := snappedf(aim_input.angle(), PI / 4.0)
		shoot_direction = Vector2i(Vector2.from_angle(aim_angle).round())

	_handle_input()
	var direction_suffix := get_idle_key_name().right(2)
	match current_action:
		ACTIONS.MELEE:
			if _spend_energy(ATTACK_ENERGY_COST):
				_play_action("melee" + direction_suffix)
				return
		ACTIONS.RANGE:
			if _spend_energy(ATTACK_ENERGY_COST):
				_play_action(SHOOT_CLIPS[shoot_direction])
				return
		ACTIONS.CAST:
			_play_action("spellcast" + direction_suffix)
			return
		ACTIONS.DASH:
			if dash_remaining <= 0.0 and _spend_energy(DASH_ENERGY_COST):
				dash_direction = Vector2(shoot_direction).normalized()
				dash_remaining = DASH_DURATION
	moving()
	
func _play_action(clip: String) -> void:
	action_playing = true
	arrow_pending = current_action == ACTIONS.RANGE
	melee_pending = current_action == ACTIONS.MELEE
	velocity = Vector2.ZERO

	anim_player.play(clip)
	anim_player.advance(0)
	anim_sprite.play(clip)

	await anim_sprite.animation_finished
	arrow_pending = false
	melee_pending = false
	action_playing = false
	
func _on_sprite_frame_changed() -> void:
	if not arrow_pending or anim_sprite.frame < SHOOT_RELEASE_FRAME:
		return

	arrow_pending = false
	var arrow := ARROW_SCENE.instantiate()
	get_parent().add_child(arrow)
	arrow.launch(global_position, Vector2(shoot_direction), self)

func _spend_energy(cost: float) -> bool:
	if energy < cost:
		return false
	energy -= cost
	Global.mc_energy_change.emit(energy)
	return true

func restore_attack_energy() -> void:
	energy = minf(MAX_ENERGY, energy + HIT_ENERGY_REFUND)

func deal_attack_damage(enemy: Object, amount: int) -> bool:
	if not enemy.has_method("take_damage"):
		return false

	# Phase 2 keeps its encounter HP in boss_hp. Other enemies expose health.
	var health_property := &"health"
	var previous_health: Variant = enemy.get(health_property)
	if previous_health == null:
		health_property = &"boss_hp"
		previous_health = enemy.get(health_property)
	enemy.take_damage(amount)
	if previous_health == null or not is_instance_valid(enemy):
		return false
	return enemy.get(health_property) < previous_health

func _check_melee_hit() -> void:
	if not melee_pending or anim_sprite.frame < MELEE_IMPACT_FRAME:
		return

	melee_pending = false
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = melee_shape.shape
	query.transform = melee_shape.global_transform
	query.collision_mask = ENEMY_COLLISION_LAYER
	var damage_confirmed := false
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if deal_attack_damage(hit.collider, MELEE_DAMAGE):
			damage_confirmed = true
	if damage_confirmed:
		Global.play_sfx(slash_hit_audio)
		restore_attack_energy()
	else:
		Global.play_sfx(slash_not_hit_audio)

func get_idle_key_name()->String:
	match current_face:
		SIDE.TOP:
			return AnimKeys.IDLE+"_t"
		SIDE.FRONT:
			return AnimKeys.IDLE+"_f"
		SIDE.RIGHT:
			return AnimKeys.IDLE+"_r"
		_:
			return AnimKeys.IDLE+"_l"
	
func moving():
	var dashing := dash_remaining > 0.0
	var speed := get_current_speed()
	var movement_speed := speed * DASH_SPEED_MULTIPLIER if dashing else speed
	var key_name = get_idle_key_name()
	var direction_x := dash_direction.x if dashing else Input.get_axis("move_left", "move_right")
	if direction_x:
		velocity.x = direction_x * movement_speed
		if (direction_x < 0):
			current_face=SIDE.LEFT
			key_name=AnimKeys.RUN+"_l"
		else:
			current_face=SIDE.RIGHT
			key_name=AnimKeys.RUN+"_r"
	else:
		velocity.x = 0.0
	var direction_y := dash_direction.y if dashing else Input.get_axis("move_up", "move_down")
	if direction_y:
		velocity.y = direction_y * movement_speed
		if (direction_y < 0):
			current_face=SIDE.TOP
			key_name=AnimKeys.RUN+"_t"
		else:
			current_face=SIDE.FRONT
			key_name=AnimKeys.RUN+"_f"
	else:
		velocity.y = 0.0
	move_and_slide()
	anim_player.play(key_name)
	if anim_sprite.animation != key_name or not anim_sprite.is_playing():
		anim_sprite.play(key_name)

func _handle_input():
	current_action = ACTIONS.NOTHING
	for key_action in KEY_ACTIONS:
		if InputMap.has_action(key_action.name) and Input.is_action_just_pressed(key_action.name):
			current_action = key_action.action
			break
func hit_effect():
	var tween = create_tween()
	tween.tween_property(anim_sprite, "modulate", Color.RED, 0.05)
	tween.tween_property(anim_sprite, "modulate", Color.WHITE, 0.15)
func take_damage(dmg):
	if not can_take_damage or health <= 0 or dmg <= 0:
		return
	health = maxi(0, health - dmg)
	hit_effect()
	print("Current Health", health)
	Global.mc_health_change.emit(health)
	if health == 0:
		can_move = false
		arrow_pending = false
		melee_pending = false
		print("kalah")
		


func take_slow(slow_value: float):
	slowed_val = max(slowed_val, slow_value)

func apply_slow(source: Object, slow_value: float) -> void:
	active_slows[source] = clampf(slow_value, 0.0, 0.95) # Batasi maks 95% agar player tidak 0 speed
	_recalculate_slow()

func remove_slow(source: Object) -> void:
	if active_slows.has(source):
		active_slows.erase(source)
		_recalculate_slow()

func _recalculate_slow() -> void:
	var highest_slow := 0.0
	
	# Iterasi semua sumber aktif (sekaligus bersihkan jika ada node yang terhapus tiba-tiba)
	for source in active_slows.keys():
		if not is_instance_valid(source):
			active_slows.erase(source)
			continue
		highest_slow = maxf(highest_slow, active_slows[source])
		
	slowed_val = highest_slow

# Saat menghitung kecepatan jalan player di _physics_process:
func get_current_speed() -> float:
	return SPEED * (1.0 - slowed_val) * stage_speed_mult

func play_bow_audio():
	Global.play_sfx(shoot_audio)
