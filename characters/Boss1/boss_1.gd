extends CharacterBody2D

@onready var state_machine := $FiniteStateMachine
@onready var anim_player := $AnimationPlayer
@export var MAX_HEALTH = 1000
var health = MAX_HEALTH
var can_be_hurt:=true

var chase_trans_id = -1
var chase_trans_name = ""
var chasing = false

func get_hp_percentage():
	return health/MAX_HEALTH
static var STATE_AMOUNT := 11
static var COOLDOWN_DURATIONS = []

static var CAN_TRANSTITION_TO:=[
	true,
	true,
	true,
	true,
	true,
	true,
	true,
	true,
	true,
	true,
	true
]
static var STATE_WEIGHT = []
var ready_times: Array[int] = []

const SPEED = 125.0
const WALK_SPEED = 100.0

func _ready() -> void:
	print("Boss Position: ", global_position)
	ready_times.resize(STATE_AMOUNT)
	ready_times.fill(0)
	STATE_WEIGHT = [
		1,
		1,
		1,
		1,
		1,
		1,
		1,
		1,
		1,
		1,
		1
	]
	COOLDOWN_DURATIONS = [
		0,
		0,
		16,
		8,
		3,
		20,
		14,
		0,
		0,
		0,
		0,
	]

func _physics_process(delta: float) -> void:
	pass
	
func _process(delta: float) -> void:
	print("Position: ", self.global_position)
	pass

func decide_next(options: Array[Global.TransitionOption]):
	print("State Weight: ",STATE_WEIGHT)
	if (options.size()==0):
		return null
	var total_weight:float = 0;
	var now: float = Time.get_unix_time_from_system()
	
	for option: Global.TransitionOption in options:
		var idx = option.idx;
		if not CAN_TRANSTITION_TO[idx]:
			continue
		if now >= ready_times[idx]:
			total_weight += STATE_WEIGHT[idx];
	if (total_weight <= 0):
		return null
	# Pass 2: Weighted random selection
	var roll: float = randf_range(0.1, total_weight)
	print("total weight: ", total_weight)
	for option in options:
		var idx: int = option.idx

		if now >= ready_times[idx]:
			roll -= STATE_WEIGHT[idx]

			if roll <= 0.0:
				ready_times[idx] = now + COOLDOWN_DURATIONS[idx]
				return option.state_name

	return null
	
func take_damage(amount: int):
	if (not can_be_hurt):
		return
	health = max(0, health-amount)
	# Play get hurt




func _on_melee_attack_body_entered(body: Node2D) -> void:
	pass # Replace with function body.
