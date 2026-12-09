extends CharacterBody2D

const Policy = preload("cycle_2_policy.gd")
const EFFECT_FRAME_SIZE := 96
enum Effect { STONE, STOMP, ROCKFALL }
enum Attack { FALLING_STONE, STOMP, LINE, CROSS }
const BOUNDS := Rect2(239, 134, 480, 470)
const WANDER_SPEED := 104.0
const WANDER_TIME := 0.65
const WANDER_BEFORE_DASH := 0.28
const DASH_MIN_DISTANCE := 135.0
const DASH_SPEED := 315.0
const DASH_WARNING := 0.12
const DASH_DURATION := 0.24
const RECOVERY_TIME := 1.1
const ROCKFALL_ATTACK_END := 2.1
const ATTACK_WARNING := 0.55
const FOLLOWUP_TARGET_TIME := 0.75
const FOLLOWUP_IMPACT_TIME := 1.22
const FOLLOWUP_RADIUS := 54.0
const FOLLOWUP_EFFECT_TIME := 0.22
const ROCKFALL_WARNING := 0.95
const ROCKFALL_TICK := 0.35
const ROCKFALL_RADIUS := 56.0
const PERFORMANCE_WINDOW := 4
const CLEAN_ROUND_DAMAGE := 9
const FIRST_ROCKFALL_ACTION := Attack.CROSS + 1
const ROCKFALL_COOLDOWN_ROUNDS := 2
const CLEAN_ROUNDS_FOR_ROCKFALL := 2
const ATTACK_STATES := ["GoldenImpact", "CavernQuake", "GoldBarrage", "CrossRift"]
const ACTION_NAMES := [
	"Golden Impact", "Cavern Quake", "Gold Barrage", "Cross Rift",
	"Golden Impact + Cave-In",
	"Cavern Quake + Cave-In",
	"Gold Barrage + Cave-In",
	"Cross Rift + Cave-In",
]
const PRIMARY_RADII := [58.0, 116.0, 40.0, 41.0]
const PRIMARY_DAMAGE := [16, 16, 11, 17]
const LINE_SPACING := 72.0
const LINE_INTERVAL := 0.18
const CROSS_DISTANCE := 86.0
const CROSS_IMPACT_TIME := 0.65
# Change this MAX HEALTH to Change The actual health
const MAX_HEALTH := 180
@export var target: CharacterBody2D
@export var log_q_learning := false
@onready var fsm: FiniteStateMachine = $FiniteStateMachine
@onready var primary_markers: Array[Sprite2D] = [$Attack, $Attack2, $Attack3, $Attack4]

var policy := Policy.new(ACTION_NAMES.size())
var boss_hp := 180
var elapsed := 0.0
var action := -1
var state := ""
var next_action_count := FIRST_ROCKFALL_ACTION
var round_start_hp := 100
var round_start_boss_hp := 180
var recent_rounds: Array[bool] = []
var rockfall_cooldown := 0
var rockfall_started := false
var skipped_ready_rockfall := false
var primary_attack: int = Attack.FALLING_STONE
var impact_centers: Array[Vector2] = []
var impact_times: Array[float] = []
var followup_center := Vector2.ZERO
var rockfall_center := Vector2.ZERO
var next_rockfall_impact := ROCKFALL_WARNING
var last_reward := 0.0
var updates := 0
var dash_ready_round := 0
var dash_count := 0
var previous_dash_time := 0.0
var time_at_range := 0.0
var first_strike_pending := false

func _ready() -> void:
	first_strike_pending = Global.stage_modifiers.get("mitro_first_strike", false) == true
	if (first_strike_pending):
		PrestageEvaluator.boss_debuf = true
	fsm.disabled = target == null
	var boss_hp := MAX_HEALTH

func player_hp() -> int:
	return maxi(0, int(target.health))

func observe_player(delta: float) -> void:
	var dash_time: float = target.dash_remaining
	if dash_time > previous_dash_time:
		dash_count += 1
	previous_dash_time = dash_time
	if global_position.distance_to(target.global_position) > 116.0:
		time_at_range += delta

func wander(delta: float) -> void:
	observe_player(delta)
	var offset := target.global_position - global_position
	var toward := offset.normalized()
	var strafe := toward.orthogonal() * (1.0 if updates % 2 == 0 else -1.0)
	var approach := clampf((offset.length() - 112.0) / 55.0, -1.0, 1.0)
	velocity = (strafe * 0.75 + toward * approach).limit_length() * WANDER_SPEED
	move_and_slide()

func wants_dash() -> bool:
	return updates >= dash_ready_round and global_position.distance_to(target.global_position) >= DASH_MIN_DISTANCE

func take_damage(amount: int) -> void:
	if not is_instance_valid(target) or action < 0 or boss_hp <= 0 or player_hp() <= 0 or amount <= 0:
		return
	boss_hp = maxi(0, boss_hp - amount)
	if boss_hp == 0:
		fsm.transition("Evaluate")
	Global.boss_health_change.emit(boss_hp)
	
func advance_attack(delta: float) -> bool:
	observe_player(delta)
	var previous := elapsed
	elapsed += delta
	_apply_primary_impacts(previous)
	if previous < FOLLOWUP_TARGET_TIME and elapsed >= FOLLOWUP_TARGET_TIME:
		followup_center = target.global_position
	if previous < FOLLOWUP_IMPACT_TIME and elapsed >= FOLLOWUP_IMPACT_TIME:
		if target.global_position.distance_to(followup_center) <= FOLLOWUP_RADIUS:
			target.take_damage(12)
	if action >= FIRST_ROCKFALL_ACTION and elapsed >= next_rockfall_impact:
		next_rockfall_impact += ROCKFALL_TICK
		if target.global_position.distance_to(rockfall_center) <= ROCKFALL_RADIUS:
			target.take_damage(8)

	_update_presentation()
	var attack_end := ROCKFALL_ATTACK_END if action >= FIRST_ROCKFALL_ACTION else FOLLOWUP_IMPACT_TIME + FOLLOWUP_EFFECT_TIME
	return player_hp() <= 0 or elapsed >= attack_end

func begin_round() -> void:
	if state.is_empty():
		state = _observe_state("normal", false)
	var rockfall_ready := next_action_count > FIRST_ROCKFALL_ACTION
	action = policy.choose(state, next_action_count, _first_available_action())
	if rockfall_ready and action < FIRST_ROCKFALL_ACTION:
		skipped_ready_rockfall = true
	round_start_hp = player_hp()
	round_start_boss_hp = boss_hp
	dash_count = 0
	previous_dash_time = float(target.dash_remaining)
	time_at_range = 0.0

func _first_available_action() -> int:
	var rockfall_ready := next_action_count > FIRST_ROCKFALL_ACTION
	var rockfall_due := not rockfall_started or skipped_ready_rockfall
	return FIRST_ROCKFALL_ACTION if rockfall_ready and rockfall_due else 0

func attack_state_name() -> String:
	return ATTACK_STATES[action % FIRST_ROCKFALL_ACTION]

func begin_attack() -> void:
	velocity = Vector2.ZERO
	elapsed = 0.0
	next_rockfall_impact = ROCKFALL_WARNING
	primary_attack = action % FIRST_ROCKFALL_ACTION
	var target_position := target.global_position
	var aim := global_position.direction_to(target_position)
	if aim == Vector2.ZERO:
		aim = Vector2.DOWN
	_prepare_primary_impacts(target_position, aim)
	# Rockfall covers the approach side and leaves the opposite side open.
	rockfall_center = _arena_point(global_position + aim * 78.0, ROCKFALL_RADIUS)
	if action >= FIRST_ROCKFALL_ACTION:
		rockfall_started = true
		skipped_ready_rockfall = false
		rockfall_cooldown = ROCKFALL_COOLDOWN_ROUNDS
	_update_presentation()

func _arena_point(point: Vector2, radius: float) -> Vector2:
	var margin := Vector2.ONE * radius
	return point.clamp(BOUNDS.position + margin, BOUNDS.end - margin)

func _prepare_primary_impacts(target_position: Vector2, aim: Vector2) -> void:
	impact_centers.clear()
	impact_times.clear()
	var radius: float = PRIMARY_RADII[primary_attack]
	match primary_attack:
		Attack.LINE:
			for index in range(3):
				impact_centers.append(_arena_point(target_position + aim * LINE_SPACING * (index - 1), radius))
				impact_times.append(ATTACK_WARNING + LINE_INTERVAL * index)
		Attack.CROSS:
			for index in range(4):
				impact_centers.append(_arena_point(global_position + aim.rotated(PI * 0.5 * index) * CROSS_DISTANCE, radius))
				impact_times.append(CROSS_IMPACT_TIME)
		_:
			impact_centers.append(global_position if primary_attack == Attack.STOMP else target_position)
			impact_times.append(ATTACK_WARNING)

func _apply_primary_impacts(previous: float) -> void:
	var radius: float = PRIMARY_RADII[primary_attack]
	for index in range(impact_centers.size()):
		var impact_time := impact_times[index]
		if previous < impact_time and elapsed >= impact_time:
			if target.global_position.distance_to(impact_centers[index]) <= radius:
				target.take_damage(PRIMARY_DAMAGE[primary_attack])
				if primary_attack == Attack.CROSS:
					break

func evaluate_round(terminal: bool) -> void:
	var damage_taken: int = round_start_hp - player_hp()
	var damage_dealt := round_start_boss_hp - boss_hp

	recent_rounds.append(damage_dealt >= CLEAN_ROUND_DAMAGE and damage_taken == 0)
	if recent_rounds.size() > PERFORMANCE_WINDOW:
		recent_rounds.pop_front()

	if action < FIRST_ROCKFALL_ACTION:
		rockfall_cooldown = maxi(0, rockfall_cooldown - 1)

	var habit := "normal"
	if dash_count >= 2:
		habit = "dash"
	elif time_at_range >= 1.2:
		habit = "jaga jarak"
	var can_use_rockfall := recent_rounds.count(true) >= CLEAN_ROUNDS_FOR_ROCKFALL and rockfall_cooldown == 0
	var next_state := _observe_state(habit, can_use_rockfall)
	next_action_count = ACTION_NAMES.size() if can_use_rockfall else FIRST_ROCKFALL_ACTION
	last_reward = damage_taken / 16.0 - damage_dealt / 36.0
	if action >= FIRST_ROCKFALL_ACTION:
		last_reward -= 0.1
	var q_before := policy.get_q_value(state, action) if log_q_learning else 0.0
	policy.learn(state, action, last_reward, next_state, 0 if terminal else next_action_count, _first_available_action())
	updates += 1
	if log_q_learning:
		print("[Q-table] Ronde %d | state=%s | aksi=%d (%s) | reward=%.3f | Q=%.3f -> %.3f" % [
			updates, state, action, ACTION_NAMES[action], last_reward, q_before, policy.get_q_value(state, action),
		])
	state = next_state

func _observe_state(habit: String, can_use_rockfall: bool) -> String:
	var distance := "dekat" if target.global_position.distance_to(global_position) <= 116 else "jauh"
	return "%s/%s/%s" % [habit, distance, "Cave-In ready" if can_use_rockfall else "Cave-In locked"]

func hide_attack_markers() -> void:
	for marker in primary_markers:
		marker.hide()
	$Followup.hide()
	$Rockfall.hide()
	$RockDebris.hide()

func _update_presentation() -> void:
	var radius: float = PRIMARY_RADII[primary_attack]
	var effect := Effect.STOMP if primary_attack in [Attack.STOMP, Attack.CROSS] else Effect.STONE
	for index in range(primary_markers.size()):
		var marker := primary_markers[index]
		if index >= impact_centers.size():
			marker.hide()
			continue
		var impact_time := impact_times[index]
		_update_marker(marker, impact_centers[index], radius, effect, elapsed < impact_time + 0.26, elapsed >= impact_time)
	_update_marker($Followup, followup_center, FOLLOWUP_RADIUS, Effect.STONE, elapsed >= FOLLOWUP_TARGET_TIME and elapsed < FOLLOWUP_IMPACT_TIME + FOLLOWUP_EFFECT_TIME, elapsed >= FOLLOWUP_IMPACT_TIME)
	var rockfall_active := action >= FIRST_ROCKFALL_ACTION and elapsed >= ROCKFALL_WARNING
	var impact_flash := rockfall_active and next_rockfall_impact - elapsed > ROCKFALL_TICK - 0.16
	_update_marker($Rockfall, rockfall_center, ROCKFALL_RADIUS, Effect.ROCKFALL, action >= FIRST_ROCKFALL_ACTION, impact_flash)
	$RockDebris.global_position = rockfall_center
	$RockDebris.visible = impact_flash

func _update_marker(marker: Sprite2D, center: Vector2, radius: float, effect: Effect, shown: bool, active: bool) -> void:
	marker.visible = shown
	marker.global_position = center
	marker.region_rect.position = Vector2(effect * EFFECT_FRAME_SIZE, EFFECT_FRAME_SIZE if active else 0)
	marker.scale = Vector2.ONE * (2.0 * radius / EFFECT_FRAME_SIZE)
	marker.modulate.a = 1.0 if active else 0.5
