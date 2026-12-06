extends CharacterBody2D

@onready var anim_player = $AnimationPlayer
@onready var anim_sprite = $AnimatedSprite2D
@onready var health := 100
var slowed_val = 0 
const SPEED := 150.0
var can_move: bool = true
var can_take_damage := true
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
	KeyAction.new("space_key", ACTIONS.DASH),
	KeyAction.new("melee_attack", ACTIONS.MELEE),
	KeyAction.new("range_attack", ACTIONS.RANGE),
	KeyAction.new("cast_key", ACTIONS.CAST),
	KeyAction.new("use_item_key", ACTIONS.USEITEM),
]

func _ready():
	Global.Player = self
	print("player position: ", global_position)

func _physics_process(delta: float) -> void:

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	
	if can_move:
		moving()
	
func get_idle_key_name()->String:
	return AnimKeys.IDLE+"_l"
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
	var key_name = get_idle_key_name()
	var direction_x := Input.get_axis("move_left", "move_right")
	var speed = get_current_speed()
	if direction_x:
		velocity.x = direction_x * speed
		if (direction_x==-1):
			current_face=SIDE.LEFT
			key_name=AnimKeys.RUN+"_l"
			if (not anim_sprite.flip_h):
				anim_sprite.flip_h = true
		else:
			current_face=SIDE.RIGHT
			key_name=AnimKeys.RUN+"_r"
			if (anim_sprite.flip_h):
				anim_sprite.flip_h = false
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
	var direction_y := Input.get_axis("move_up", "move_down")
	if direction_y:
		velocity.y = direction_y * speed
		if (direction_y==-1):
			current_face=SIDE.TOP
			key_name=AnimKeys.RUN+"_t"
		else:
			current_face=SIDE.FRONT
			key_name=AnimKeys.RUN+"_f"
	else:
		velocity.y = move_toward(velocity.y, 0, speed)
	move_and_slide()
	anim_player.play(key_name)

func _handle_input():
	current_action = ACTIONS.NOTHING
	for key_action in KEY_ACTIONS:
		if (Input.is_action_just_pressed(key_action.name)):
			current_action = key_action.action
			break
	
func take_damage(dmg):
	if (not can_take_damage):
		return
	health-=dmg
	if (health<=0):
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
	return SPEED * (1.0 - slowed_val)
