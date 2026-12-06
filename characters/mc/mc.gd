extends CharacterBody2D

@onready var anim_player = $AnimationPlayer
@onready var anim_sprite = $AnimatedSprite2D
@export var MAX_HEALTH := 100 
var health := 100
var slowed_val = 0 
const SPEED := 150.0
const DASH_SPEED_MULTIPLIER := 2.5
const DASH_DURATION := 0.22
const ARROW_SCENE := preload("res://characters/mc/projectiles/arrow.tscn")
const SHOOT_RELEASE_FRAME := 9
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
var can_move: bool = true
var can_take_damage := true
var action_playing := false
var arrow_pending := false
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
	Global.Player = self
	anim_sprite.frame_changed.connect(_on_sprite_frame_changed)
	print("player position: ", global_position)
	health = MAX_HEALTH
	Global.mc_loaded.emit()

func _physics_process(delta: float) -> void:
	dash_remaining = maxf(0.0, dash_remaining - delta)
	if action_playing or not can_move:
		return

	var aim_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dash_remaining <= 0.0 and aim_input != Vector2.ZERO:
		var aim_angle := snappedf(aim_input.angle(), PI / 4.0)
		shoot_direction = Vector2i(Vector2.from_angle(aim_angle).round())

	_handle_input()
	var direction_suffix := get_idle_key_name().right(2)
	match current_action:
		ACTIONS.MELEE:
			_play_action("melee" + direction_suffix)
		ACTIONS.RANGE:
			_play_action(SHOOT_CLIPS[shoot_direction])
		ACTIONS.CAST:
			_play_action("spellcast" + direction_suffix)
		ACTIONS.DASH:
			if dash_remaining <= 0.0:
				dash_direction = Vector2(shoot_direction).normalized()
				dash_remaining = DASH_DURATION
			moving()
		_:
			moving()
	
func _play_action(clip: String) -> void:
	action_playing = true
	arrow_pending = current_action == ACTIONS.RANGE
	velocity = Vector2.ZERO

	anim_player.play(clip)
	anim_player.advance(0)
	anim_sprite.play(clip)

	await anim_sprite.animation_finished
	arrow_pending = false
	action_playing = false
	
func _on_sprite_frame_changed() -> void:
	if not arrow_pending or anim_sprite.frame < SHOOT_RELEASE_FRAME:
		return

	arrow_pending = false
	var arrow := ARROW_SCENE.instantiate()
	get_parent().add_child(arrow)
	arrow.launch(global_position, Vector2(shoot_direction))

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
	
func take_damage(dmg):
	if not can_take_damage:
		return
	health-=dmg
	if (health<=0):
		print("kalah")
	Global.mc_health_change.emit(health)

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
	return SPEED * (1.0 - slowed_val)
