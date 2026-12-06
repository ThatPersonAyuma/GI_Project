extends Node2D

const Policy = preload("cycle_2_policy.gd")
const EFFECT_FRAME_SIZE := 96
enum Effect { STONE, STOMP, ROCKFALL }
const BOUNDS := Rect2(239, 134, 480, 470)
@onready var mitro_position: Vector2 = $Mitro.position
const ROUND_TIME := 2.1
const ATTACK_WARNING := 0.55
const FOLLOWUP_TARGET_TIME := 0.75
const FOLLOWUP_IMPACT_TIME := 1.22
const FOLLOWUP_RADIUS := 54.0
const ROCKFALL_WARNING := 0.95
const ROCKFALL_TICK := 0.35
const ROCKFALL_RADIUS := 56.0
const PERFORMANCE_WINDOW := 4
const CLEAN_ROUNDS_FOR_ROCKFALL := 2
const ACTION_NAMES := ["Batu jatuh", "Hentakan", "Batu jatuh + guguran", "Hentakan + guguran"]

@onready var target = $TestTarget
@onready var camera: Camera2D = $Camera2D
@onready var fsm: FiniteStateMachine = $FiniteStateMachine

var policy := Policy.new()
var boss_hp := 180
var elapsed := 0.0
var action := -1
var state := ""
var next_action_count := 2
var round_start_hp := 100
var round_start_boss_hp := 180
var recent_rounds: Array[bool] = []
var rockfall_cooldown := 0
var attack_center := Vector2.ZERO
var followup_center := Vector2.ZERO
var rockfall_center := Vector2.ZERO
var next_rockfall_impact := ROCKFALL_WARNING
var last_reward := 0.0
var updates := 0

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

func _fit_camera() -> void:
	var viewport_size := get_viewport_rect().size
	camera.zoom = Vector2.ONE * minf(viewport_size.x / 960.0, viewport_size.y / 700.0)

func take_damage(amount: int) -> void:
	if boss_hp <= 0 or target.hp <= 0 or fsm.current_state.name not in [&"BatuJatuh", &"Hentakan"]:
		return
	boss_hp = maxi(0, boss_hp - amount)
	if boss_hp == 0:
		fsm.transition("Evaluate")

func advance_attack(delta: float) -> bool:
	var dodging: bool = target.step(delta, BOUNDS)
	var previous := elapsed
	elapsed += delta
	if previous < ATTACK_WARNING and elapsed >= ATTACK_WARNING and not dodging:
		var attack_radius := 116.0 if action % 2 == 1 else 58.0
		if target.player.distance_to(attack_center) <= attack_radius:
			target.take_damage(16)
	if previous < FOLLOWUP_TARGET_TIME and elapsed >= FOLLOWUP_TARGET_TIME:
		followup_center = target.player
	if previous < FOLLOWUP_IMPACT_TIME and elapsed >= FOLLOWUP_IMPACT_TIME and not dodging:
		if target.player.distance_to(followup_center) <= FOLLOWUP_RADIUS:
			target.take_damage(12)
	if action >= 2 and elapsed >= next_rockfall_impact:
		next_rockfall_impact += ROCKFALL_TICK
		if not dodging and target.player.distance_to(rockfall_center) <= ROCKFALL_RADIUS:
			target.take_damage(8)

	_update_presentation()
	return target.hp <= 0 or elapsed >= ROUND_TIME

func begin_round() -> void:
	if state.is_empty():
		state = _observe_state("normal", false)
	action = policy.choose(state, next_action_count)
	round_start_hp = target.hp
	round_start_boss_hp = boss_hp
	target.dodges = 0
	target.running_time = 0
	elapsed = 0
	next_rockfall_impact = ROCKFALL_WARNING
	attack_center = mitro_position if action % 2 == 1 else target.player
	# Rockfall covers the approach side and leaves the opposite side open.
	var offset: Vector2 = (target.player - mitro_position).normalized()
	if offset == Vector2.ZERO:
		offset = Vector2.DOWN
	rockfall_center = (mitro_position + offset * 78).clamp(BOUNDS.position + Vector2.ONE * ROCKFALL_RADIUS, BOUNDS.end - Vector2.ONE * ROCKFALL_RADIUS)
	if action >= 2:
		rockfall_cooldown = 3
	_update_presentation()

func evaluate_round(terminal: bool) -> void:
	var damage_taken: int = round_start_hp - target.hp
	var damage_dealt := round_start_boss_hp - boss_hp

	recent_rounds.append(damage_dealt >= 18 and damage_taken == 0)
	if recent_rounds.size() > PERFORMANCE_WINDOW:
		recent_rounds.pop_front()

	if action < 2:
		rockfall_cooldown = maxi(0, rockfall_cooldown - 1)

	var habit := "normal"
	if target.dodges >= 2:
		habit = "dodge"
	elif target.running_time >= 0.85:
		habit = "lari"
	var can_use_rockfall := recent_rounds.count(true) >= CLEAN_ROUNDS_FOR_ROCKFALL and rockfall_cooldown == 0
	var next_state := _observe_state(habit, can_use_rockfall)
	next_action_count = 4 if can_use_rockfall else 2
	last_reward = damage_taken / 16.0 - damage_dealt / 36.0
	if action >= 2:
		last_reward -= 0.1
	policy.learn(state, action, last_reward, next_state, 0 if terminal else next_action_count)
	updates += 1
	state = next_state

func _observe_state(habit: String, can_use_rockfall: bool) -> String:
	var distance := "dekat" if target.player.distance_to(mitro_position) <= 116 else "jauh"
	return "%s/%s/%s" % [habit, distance, "guguran siap" if can_use_rockfall else "guguran terkunci"]

func finish_presentation() -> void:
	_update_presentation()
	$Attack.hide()
	$Followup.hide()
	$Rockfall.hide()
	$RockDebris.hide()

func _update_presentation() -> void:
	var attack_radius := 116.0 if action % 2 == 1 else 58.0
	var attack_effect := Effect.STOMP if action % 2 == 1 else Effect.STONE
	_update_marker($Attack, attack_center, attack_radius, attack_effect, elapsed < ATTACK_WARNING + 0.26, elapsed >= ATTACK_WARNING)
	_update_marker($Followup, followup_center, FOLLOWUP_RADIUS, Effect.STONE, elapsed >= FOLLOWUP_TARGET_TIME and elapsed < FOLLOWUP_IMPACT_TIME + 0.22, elapsed >= FOLLOWUP_IMPACT_TIME)
	var rockfall_active := action >= 2 and elapsed >= ROCKFALL_WARNING
	var impact_flash := rockfall_active and next_rockfall_impact - elapsed > ROCKFALL_TICK - 0.16
	_update_marker($Rockfall, rockfall_center, ROCKFALL_RADIUS, Effect.ROCKFALL, action >= 2, impact_flash)
	$RockDebris.position = rockfall_center
	$RockDebris.visible = impact_flash
	$HUD/Health.text = "HP %d     ENERGI %d     MITRO %d     |     %s" % [target.hp, int(target.energy), boss_hp, ACTION_NAMES[action]]
	$HUD/Status.text = "%s   |   Bersih %d/%d ronde   |   Update %d   |   Reward %.2f" % [state, recent_rounds.count(true), recent_rounds.size(), updates, last_reward]
	$HUD/Result.visible = target.hp <= 0 or boss_hp <= 0
	if $HUD/Result.visible:
		$HUD/Result.text = "MITRO KALAH" if boss_hp == 0 else "PEMAIN KALAH"

func _update_marker(marker: Sprite2D, center: Vector2, radius: float, effect: Effect, shown: bool, active: bool) -> void:
	marker.visible = shown
	marker.position = center
	marker.region_rect.position = Vector2(effect * EFFECT_FRAME_SIZE, EFFECT_FRAME_SIZE if active else 0)
	marker.scale = Vector2.ONE * (2.0 * radius / EFFECT_FRAME_SIZE)
	marker.modulate.a = 1.0 if active else 0.5
