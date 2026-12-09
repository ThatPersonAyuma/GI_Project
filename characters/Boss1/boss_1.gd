extends CharacterBody2D

@onready var state_machine := $FiniteStateMachine
@onready var anim_player := $AnimationPlayer
@onready var sprite := $AnimatedSprite2D
@onready var jump_area := $JumpHitbox
@export var MAX_HEALTH = 1000.0
var health = MAX_HEALTH
@export var can_be_hurt:=true
var boss_phase = 1
var chase_trans_id = -1
var chase_trans_name = ""
var chasing = false
var first_strike_pending := false

func get_hp_percentage():
	return health/MAX_HEALTH
static var STATE_AMOUNT := 11
static var COOLDOWN_DURATIONS = []

static var CAN_TRANSTITION_TO:=[]
static var STATE_WEIGHT = []
static var CAN_TRANSTITION_TO_FIXED := []
var ready_times: Array[int] = []

const SPEED = 125.0
const WALK_SPEED = 100.0
@export_group("1. Enter")
@export var enter_weight: float = 1.0
@export var enter_cooldown: float = 0.0
@export var enter_can_transition: bool = true

@export_group("2. Wondering")
@export var wondering_weight: float = 1.0
@export var wondering_cooldown: float = 0.0
@export var wondering_can_transition: bool = true

@export_group("3. Dash")
@export var dash_weight: float = 1.0
@export var dash_cooldown: float = 16.0
@export var dash_can_transition: bool = true

@export_group("4. Range")
@export var range_weight: float = 1.0
@export var range_cooldown: float = 8.0
@export var range_can_transition: bool = true

@export_group("5. Jump")
@export var jump_weight: float = 1.0
@export var jump_cooldown: float = 3.0
@export var jump_can_transition: bool = true

@export_group("6. Meele")
@export var meele_weight: float = 1.0
@export var meele_cooldown: float = 20.0
@export var meele_can_transition: bool = true

@export_group("7. Spawn")
@export var spawn_weight: float = 1.0
@export var spawn_cooldown: float = 14.0
@export var spawn_can_transition: bool = true

@export_group("8. Spit")
@export var spit_weight: float = 1.0
@export var spit_cooldown: float = 0.0
@export var spit_can_transition: bool = true

@export_group("9. Phase Change")
@export var phase_change_weight: float = 1.0
@export var phase_change_cooldown: float = 0.0
@export var phase_change_can_transition: bool = true

@export_group("10. Exit")
@export var exit_weight: float = 1.0
@export var exit_cooldown: float = 0.0
@export var exit_can_transition: bool = true

@export_group("11. Chase")
@export var chase_weight: float = 1.0
@export var chase_cooldown: float = 0.0
@export var chase_can_transition: bool = true

func _ready() -> void:
	first_strike_pending = Global.stage_modifiers.get("mitro_first_strike", false) == true
	if (first_strike_pending):
		PrestageEvaluator.boss_debuf = true
	ready_times.resize(STATE_AMOUNT)
	ready_times.fill(0.0)
	health = MAX_HEALTH
	STATE_WEIGHT = [
		enter_weight,
		wondering_weight,
		dash_weight,
		range_weight,
		jump_weight,
		meele_weight,
		spawn_weight,
		spit_weight,
		phase_change_weight,
		exit_weight,
		dash_weight,
	]
	COOLDOWN_DURATIONS = [
		enter_cooldown,
		wondering_cooldown,
		dash_cooldown,
		range_cooldown,
		jump_cooldown,
		meele_cooldown,
		spawn_cooldown,
		spit_cooldown,
		phase_change_cooldown,
		exit_cooldown,
		dash_cooldown,
	]

	CAN_TRANSTITION_TO = [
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
		true,
	]
	CAN_TRANSTITION_TO_FIXED = [
		enter_can_transition,
		wondering_can_transition,
		dash_can_transition,
		range_can_transition,
		jump_can_transition,
		meele_can_transition,
		spawn_can_transition,
		spit_can_transition,
		phase_change_can_transition,
		exit_can_transition,
		dash_can_transition,
	]
	print("data awal transition to: ", CAN_TRANSTITION_TO)
func _physics_process(delta: float) -> void:
	pass
	
func _process(delta: float) -> void:
	pass

func decide_next(options: Array[Global.TransitionOption]):
	var now: float = Time.get_unix_time_from_system()
	for option in options:
		var idx = option.idx

		print(
			option.state_name,
			" | ENABLED: ", CAN_TRANSTITION_TO[idx],
			" | FIXED: ", CAN_TRANSTITION_TO_FIXED[idx],
			" | READY: ", now >= ready_times[idx],
			" | WEIGHT: ", STATE_WEIGHT[idx]
		)
	if (options.size()==0):
		return null
	var total_weight:float = 0;
	
	
	for option: Global.TransitionOption in options:
		var idx = option.idx;
		if not (CAN_TRANSTITION_TO[idx] and CAN_TRANSTITION_TO_FIXED[idx]):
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
		if not (CAN_TRANSTITION_TO[idx] and CAN_TRANSTITION_TO_FIXED[idx]):
			continue
		if now >= ready_times[idx]:
			roll -= STATE_WEIGHT[idx]

			if roll <= 0.0 and STATE_WEIGHT[idx]>0:
				ready_times[idx] = now + COOLDOWN_DURATIONS[idx]
				return option.state_name

	return null
	
func hit_effect():
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.YELLOW, 0.05)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	
func take_damage(amount: int):
	if (not can_be_hurt):
		return
	hit_effect()
	health = max(0, health-amount)
	eval_hp()
	Global.boss_health_change.emit(health)
	if (health == 0):
		Global.Player.can_take_damage = false
		
func eval_hp():
	var health_percentage = get_hp_percentage()

	print("Health:", health_percentage)

	if health_percentage <= 0.0:
		state_machine.transition("PhaseChange")
		return

	var target_phase = boss_phase

	if health_percentage < 0.5:
		target_phase = 3
	elif health_percentage < 0.75:
		target_phase = 2
	if (target_phase!=boss_phase):
		boss_phase = target_phase
		state_machine.transition("PhaseChange")

func _on_melee_attack_body_entered(body: Node2D) -> void:
	pass # Replace with function body.

func check_damage_jump():
	if jump_area.overlaps_body(Global.Player):
		Global.Player.take_damage(Global.BOSS_CONFIG.DMG_JUMP)
