extends CharacterBody2D
## Boss Stage 3: Mitro (fase 1) lalu berubah menjadi Slime Krakatau (fase 2).
## Struktur mengikuti Boss1: controller ini menyimpan data dan pemilihan serangan
## (acak berbobot + cooldown), sedangkan perilaku tiap serangan ada di node State FSM.

signal transformed ## Dipancarkan saat berubah jadi Slime Krakatau (Stage 3 menyalakan lava).
signal defeated

enum Move { SPAWN_ANTEK, METEOR_RAIN, SPAWN_LAVA }
const MOVE_STATE := ["SpawnAntek", "MeteorRain", "SpawnLava"]
const MOVE_LABEL := ["Panggil antek", "Hujan meteor", "Antek lava"]
const PHASE_MOVES := {
	1: [Move.SPAWN_ANTEK],
	2: [Move.METEOR_RAIN, Move.SPAWN_LAVA],
}
const MOB_GROUP := &"mobs"

@export var MAX_HEALTH := 400
@export_range(0.1, 0.9) var phase_2_threshold := 0.5 ## Berubah wujud saat HP <= persentase ini.
@export var arena := Rect2(239, 134, 480, 470) ## Batas arena untuk gerak, meteor, dan lava.

@export_group("Wujud")
@export var texture_phase_1: Texture2D
@export var texture_phase_2: Texture2D
@export var krakatau_scale := 1.3 ## Slime Krakatau lebih besar dari Mitro.
@export var krakatau_tint := Color(1.25, 0.95, 0.8) ## Cahaya lava saat jadi Slime Krakatau.

@export_group("Gerak")
@export var speed_phase_1 := 70.0
@export var speed_phase_2 := 95.0
@export var keep_distance := 150.0 ## Jarak yang dijaga dari player saat Wander.
@export var think_delay := Vector2(1.2, 2.2) ## Lama Wander sebelum memilih serangan.

@export_group("Serangan")
@export var move_weights: Array[float] = [1.0, 1.4, 1.0]
@export var move_cooldowns: Array[float] = [7.0, 5.0, 9.0]
@export var contact_damage := 10
@export var contact_interval := 0.8

## Hook modifier prestage (fuzzy). Default netral; belum disambungkan ke prestage_evaluator.
var minion_mult := 1.0
var meteor_damage_mult := 1.0

var health := MAX_HEALTH
var phase := 1
var can_be_hurt := true
var phase_change_pending := false
var current_move_label := "Bersiap"
var clock := 0.0 ## Jam internal boss, dipakai untuk cooldown.
var ready_at: Array[float] = [0.0, 0.0, 0.0]
var can_use: Array[bool] = [true, true, true] ## Diatur state sesuai sisa pool.

var sprite_base_scale := Vector2.ONE
var base_modulate := Color.WHITE
var _wander_velocity := Vector2.ZERO
var _wander_timer := 0.0
var _strafe_sign := 1.0
var _contact_timer := 0.0
var _player_in_contact := false
var first_strike_pending := false

@onready var fsm: FiniteStateMachine = $FiniteStateMachine
@onready var sprite: Sprite2D = $Sprite
@onready var contact_area: Area2D = $ContactArea

func _ready() -> void:
	health = MAX_HEALTH
	first_strike_pending = Global.stage_modifiers.get("mitro_first_strike", false) == true
	if (first_strike_pending):
		PrestageEvaluator.boss_debuf = true
	sprite_base_scale = sprite.scale
	if texture_phase_1:
		sprite.texture = texture_phase_1
	contact_area.body_entered.connect(func(b): if b == Global.Player: _player_in_contact = true)
	contact_area.body_exited.connect(func(b): if b == Global.Player: _player_in_contact = false)

func _physics_process(delta: float) -> void:
	clock += delta
	if health <= 0:
		return
	_contact_timer -= delta
	if _player_in_contact and _contact_timer <= 0.0 and is_instance_valid(Global.Player):
		Global.Player.take_damage(contact_damage)
		_contact_timer = contact_interval

func get_hp_percentage() -> float:
	return float(health) / float(MAX_HEALTH)

func current_speed() -> float:
	return speed_phase_1 if phase == 1 else speed_phase_2

## Pilih serangan berikutnya secara acak berbobot dari serangan fase ini yang siap (cooldown habis dan pool tersedia).
func decide_next() -> String:
	var options: Array = []
	var total := 0.0
	for move in PHASE_MOVES[phase]:
		if can_use[move] and clock >= ready_at[move]:
			options.append(move)
			total += move_weights[move]
	if options.is_empty() or total <= 0.0:
		return ""
	var roll := randf() * total
	for move in options:
		roll -= move_weights[move]
		if roll <= 0.0:
			return use_move(move)
	return use_move(options.back())

func use_move(move: int) -> String:
	ready_at[move] = clock + move_cooldowns[move]
	current_move_label = MOVE_LABEL[move]
	return MOVE_STATE[move]

## Gerak Wander: jaga jarak dari player (seek/flee), belok acak, dan tidak menumpuk dengan antek.
func wander_move(delta: float) -> void:
	if not is_instance_valid(Global.Player):
		velocity = Vector2.ZERO
		return
	var speed := current_speed()
	var player_pos := Global.Player.global_position
	var distance := global_position.distance_to(player_pos)

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_velocity = Steering.wander(_wander_velocity, speed, 0.9)
		_wander_timer = randf_range(0.6, 1.2)
		if randf() < 0.3:
			_strafe_sign = -_strafe_sign

	var desired := Vector2.ZERO
	if distance > keep_distance + 30.0:
		desired += Steering.seek(global_position, player_pos, speed)
	elif distance < keep_distance - 30.0:
		desired += Steering.flee(global_position, player_pos, speed)
	else:
		desired += global_position.direction_to(player_pos).orthogonal() * speed * _strafe_sign
	desired += _wander_velocity * 0.5
	desired += Steering.separation(self, MOB_GROUP, 70.0) * speed * 1.5
	# Dorong kembali ke tengah kalau terlalu dekat tepi arena.
	var inner := arena.grow(-60.0)
	if not inner.has_point(global_position):
		desired += Steering.seek(global_position, arena.get_center(), speed) * 1.5
	velocity = desired.limit_length(speed)
	move_and_slide()

func stop_moving() -> void:
	velocity = Vector2.ZERO

func clamp_to_arena(point: Vector2, margin := 24.0) -> Vector2:
	return point.clamp(arena.position + Vector2.ONE * margin, arena.end - Vector2.ONE * margin)

func take_damage(amount: int) -> void:
	if not can_be_hurt or health <= 0 or amount <= 0:
		return
	health = maxi(0, health - amount)
	_flash(Color(1.6, 1.6, 1.6))
	if health == 0:
		can_be_hurt = false
		fsm.transition("Exit")
		return
	if phase == 1 and not phase_change_pending and get_hp_percentage() <= phase_2_threshold:
		phase_change_pending = true
	Global.boss_health_change.emit(health)

func become_krakatau() -> void:
	phase = 2
	phase_change_pending = false
	if texture_phase_2:
		sprite.texture = texture_phase_2
	# Sprite Stage 3 cuma satu, jadi wujud Krakatau dibedakan lewat ukuran dan cahaya.
	sprite_base_scale *= krakatau_scale
	sprite.scale = sprite_base_scale
	base_modulate = krakatau_tint
	sprite.modulate = base_modulate
	$BodyCollision.scale = Vector2.ONE * krakatau_scale
	$ContactArea.scale = Vector2.ONE * krakatau_scale
	transformed.emit()

## Hook modifier prestage Stage 3 (hasil fuzzy prestage_evaluator). Belum dipanggil dari mana pun.
func apply_stage_modifiers(mods: Dictionary) -> void:
	var tekanan: float = mods.get("tekanan_mitra", 0.5)
	var safety: float = mods.get("badag_safety_mult", 1.0)
	if (tekanan > 0.5 and safety > 2):
		PrestageEvaluator.boss_debuf = true
	minion_mult = lerpf(0.75, 1.5, tekanan)
	meteor_damage_mult = clampf(2.0 - safety, 0.7, 1.35)

func _flash(color: Color) -> void:
	sprite.modulate = color
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", base_modulate, 0.15)
