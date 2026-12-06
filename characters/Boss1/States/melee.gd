extends State

@onready var boss := $"../.."
@onready var melee_area: Area2D = $"../../MeleeAttack"
@onready var temp: Control = $"../../MeleeAttack/ColorRect"
@onready var hand: Control = $"../../MeleeAttack/TextureRect"

@export var IN_AREA_WEIGHT: int = 2
@export var reveal_duration: float = 0.3
@export var strike_duration: float = 0.2
@export var windup_distance: float = 20.0
@export var lunge_distance: float = 20.0
@export var recovery_lag: float = 0.25
@export var damage_amount: int = 10

var is_player_in := false
var idx := -1
var dash_idx := -1

var _active_tween: Tween
var _hand_base_pos: Vector2
var _has_dealt_damage := false
var _is_attack_active := false

func _ready() -> void:
	idx = Global.get_idx("Melee")
	dash_idx = Global.get_idx("Dash")

	if hand:
		_hand_base_pos = hand.position
		hand.visible = false
	if temp:
		temp.visible = false

func enter() -> void:
	if not is_player_in:
		print("transition to chase")
		boss.chase_trans_name = "Melee"
		boss.chasing = true
		boss.chase_trans_id = idx
		call_deferred("transition", "Chase")
		return

	_has_dealt_damage = false
	_is_attack_active = false
	prepare()
	await _run_melee_sequence()

	if get_parent().current_state != self:
		return

	postpare()
	transition("Wander")

func exit() -> void:
	_is_attack_active = false
	_kill_tween()
	_reset_visuals()

func _run_melee_sequence() -> void:
	# 1. Reveal area merah (temp) selama 0.3 detik
	if temp:
		temp.visible = true

	if reveal_duration > 0.0:
		await get_tree().create_timer(reveal_duration).timeout
		if get_parent().current_state != self:
			return

	# 2. Tampilkan hand di posisi dasar (sudah berotasi bersama MeleeAttack)
	if hand:
		hand.visible = true
		hand.position = _hand_base_pos

	# Karena hand adalah child dari MeleeAttack yang sudah look_at(),
	# arah depan lokalnya selalu Vector2.RIGHT (+X) dan mundur selalu Vector2.LEFT (-X).
	var windup_pos := _hand_base_pos + (Vector2.LEFT * windup_distance)
	var lunge_pos := _hand_base_pos + (Vector2.RIGHT * lunge_distance)

	_kill_tween()
	_active_tween = create_tween()
	_active_tween.set_parallel(false)

	var half_time := strike_duration * 0.5

	# Mundur 20px
	_active_tween.tween_property(hand, "position", windup_pos, half_time)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Aktifkan jendela strike tepat saat mulai maju
	_active_tween.tween_callback(func() -> void:
		_is_attack_active = true
		_check_hit_overlap()
	)

	# Maju 20px ke arah target
	_active_tween.tween_property(hand, "position", lunge_pos, half_time)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	# Cek overlap lagi di puncak strike
	_active_tween.tween_callback(func() -> void:
		_check_hit_overlap()
		_is_attack_active = false
	)

	await _active_tween.finished
	_is_attack_active = false
	if get_parent().current_state != self:
		return

	# 3. Reset lag / recovery
	if recovery_lag > 0.0:
		await get_tree().create_timer(recovery_lag).timeout
		if get_parent().current_state != self:
			return

func _check_hit_overlap() -> void:
	if _has_dealt_damage or not melee_area:
		return

	melee_area.force_update_transform()
	var bodies := melee_area.get_overlapping_bodies()
	print("check damage, bodies: ", bodies)

	for body in bodies:
		if body == Global.Player:
			_has_dealt_damage = true
			print("take damage")
			if body.has_method("take_damage"):
				body.take_damage(damage_amount)
			break

func prepare() -> void:
	if melee_area:
		melee_area.monitoring = true
		melee_area.look_at(Global.aim_smart(boss))
		melee_area.force_update_transform()

	if temp:
		temp.visible = false
	if hand:
		hand.visible = false
		hand.position = _hand_base_pos

func postpare() -> void:
	_is_attack_active = false
	_reset_visuals()

func _reset_visuals() -> void:
	if temp:
		temp.visible = false
	if hand:
		hand.visible = false
		hand.position = _hand_base_pos

func _kill_tween() -> void:
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null

func _on_melee_area_body_entered(body: Node2D) -> void:
	if body == Global.Player:
		print("Player melee area in ", boss.chasing, boss.chase_trans_id == idx)
		is_player_in = true
		boss.STATE_WEIGHT[idx] += IN_AREA_WEIGHT
		boss.STATE_WEIGHT[dash_idx] += IN_AREA_WEIGHT
		if boss.chasing and boss.chase_trans_id == idx:
			print("Emit")
			Global.CHASING.emit(idx)
		if _is_attack_active:
			_check_hit_overlap()

func _on_melee_area_body_exited(body: Node2D) -> void:
	if body == Global.Player:
		is_player_in = false
		boss.STATE_WEIGHT[idx] -= IN_AREA_WEIGHT
		boss.STATE_WEIGHT[dash_idx] -= IN_AREA_WEIGHT
