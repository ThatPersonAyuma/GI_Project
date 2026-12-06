extends CharacterBody2D # Ganti ke Node2D jika root-mu Node2D (hapus move_and_slide)

signal finished # Sinyal ke Boss saat slime mati dan kembali ke pool

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var hitbox: Area2D = $HitBox
@onready var trigger_shape: CollisionShape2D = $Trigger/CollisionShape2D
@onready var main_collider: CollisionShape2D = $CollisionShape2D

@export var MAX_HEALTH: int = 100
@export var SPEED: float = 85.0
@export var attack_cooldown: float = 1.0

@export_group("Steering")
@export var chase_radius: float = 300.0       # Player lebih dekat dari ini -> seek, selain itu wander
@export var wander_speed_ratio: float = 0.6   # Kecepatan wander = SPEED * ratio
@export var wander_interval: float = 0.6      # Detik antar perubahan arah wander
@export var separation_radius: float = 40.0
@export var separation_weight: float = 2.5

const MOB_GROUP := &"mobs"
var wander_velocity := Vector2.ZERO
var wander_timer: float = 0.0

var health: int = 0
var is_active: bool = false
var is_attacking: bool = false
var is_dead: bool = false
var player_in_trigger: bool = false
var cooldown_timer: float = 0.0

class AnimName:
	const DEFAULT = "default"
	const ATTACK = "attack"
	const HURT = "hurt"
	const DEATH = "death"

func _ready() -> void:
	# body_exited belum disambung di blue_slime.tscn (lava_slime.tscn tidak punya sambungan sama sekali),
	# sehingga player_in_trigger tidak pernah kembali false dan slime terus menyerang di tempat.
	var trigger: Area2D = $Trigger
	if not trigger.body_entered.is_connected(_on_trigger_body_entered):
		trigger.body_entered.connect(_on_trigger_body_entered)
	if not trigger.body_exited.is_connected(_on_trigger_body_exited):
		trigger.body_exited.connect(_on_trigger_body_exited)
	# Nonaktifkan saat pertama kali masuk pool
	end()

func _physics_process(delta: float) -> void:
	if not is_active or is_dead:
		return

	if cooldown_timer > 0.0:
		cooldown_timer -= delta

	# Jika player masih di dalam area trigger dan cooldown habis, serang lagi
	if player_in_trigger and not is_attacking and cooldown_timer <= 0.0:
		attack()
		return

	if is_attacking:
		velocity = Vector2.ZERO
		return

	# Steering: seek kalau player dekat, wander kalau jauh, plus separation antar mob
	var desired := Vector2.ZERO
	if is_instance_valid(Global.Player) and global_position.distance_to(Global.Player.global_position) <= chase_radius:
		desired = Steering.seek(global_position, Global.Player.global_position, SPEED)
	else:
		wander_timer -= delta
		if wander_timer <= 0.0:
			wander_velocity = Steering.wander(wander_velocity, SPEED * wander_speed_ratio)
			wander_timer = wander_interval
		desired = wander_velocity

	desired += Steering.separation(self, MOB_GROUP, separation_radius) * SPEED * separation_weight
	velocity = desired.limit_length(SPEED)
	move_and_slide()

# Dipanggil oleh Boss saat men-spawn slime dari pool
func setup(start_pos: Vector2) -> void:
	global_position = start_pos
	health = MAX_HEALTH
	is_active = true
	is_attacking = false
	is_dead = false
	player_in_trigger = false
	cooldown_timer = 0.0
	wander_velocity = Vector2.ZERO
	wander_timer = 0.0
	add_to_group(MOB_GROUP)

	visible = true
	main_collider.set_deferred("disabled", false)
	trigger_shape.set_deferred("disabled", false)
	anim.play(AnimName.DEFAULT)

# Mengembalikan slime ke pool (nonaktif)
func end() -> void:
	is_active = false
	is_attacking = false
	visible = false
	velocity = Vector2.ZERO
	remove_from_group(MOB_GROUP)
	anim.stop()
	main_collider.set_deferred("disabled", true)
	trigger_shape.set_deferred("disabled", true)
	finished.emit()

func attack() -> void:
	if is_attacking or is_dead or not is_active:
		return
	is_attacking = true
	velocity = Vector2.ZERO
	anim.play(AnimName.ATTACK)

	# Tunggu animasi attack selesai (atau panggil calculate_dmg() dari frame tertentu di AnimationPlayer)
	await anim.animation_finished
	if not is_active or is_dead:
		return

	calculate_dmg()
	is_attacking = false
	cooldown_timer = attack_cooldown
	anim.play(AnimName.DEFAULT)

func calculate_dmg() -> void:
	var overlaps := hitbox.get_overlapping_bodies()
	for overlap in overlaps:
		if overlap == Global.Player:
			overlap.take_damage(Global.BOSS_CONFIG.DMG_BLUE_SLIME)
			break

func take_damage(amount: int) -> void:
	if not is_active or is_dead:
		return

	health = max(0, health - amount)
	_flash_hit()
	if health <= 0:
		die()
	else:
		# Feedback animasi hurt singkat jika tidak sedang menyerang
		if not is_attacking:
			anim.play(AnimName.HURT)
			await anim.animation_finished
			if is_active and not is_dead and not is_attacking:
				anim.play(AnimName.DEFAULT)

## Kedip putih tiap kena hit. Animasi hurt dilewati saat slime sedang menyerang,
## jadi tanpa ini pukulan dari jarak dekat terlihat tidak berefek.
func _flash_hit() -> void:
	var sprite: CanvasItem = $AnimatedSprite2D
	sprite.modulate = Color(2.0, 2.0, 2.0)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)

func die() -> void:
	is_dead = true
	is_attacking = false
	velocity = Vector2.ZERO
	remove_from_group(MOB_GROUP)
	main_collider.set_deferred("disabled", true)
	trigger_shape.set_deferred("disabled", true)

	anim.play(AnimName.DEATH)
	await anim.animation_finished
	end()

func _on_trigger_body_entered(body: Node2D) -> void:
	if not is_active or is_dead:
		return
	if body == Global.Player:
		player_in_trigger = true
		if not is_attacking and cooldown_timer <= 0.0:
			attack()

func _on_trigger_body_exited(body: Node2D) -> void:
	if body == Global.Player:
		player_in_trigger = false
