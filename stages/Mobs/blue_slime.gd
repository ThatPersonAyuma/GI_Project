extends CharacterBody2D # Ganti ke Node2D jika root-mu Node2D (hapus move_and_slide)

signal finished # Sinyal ke Boss saat slime mati dan kembali ke pool

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $HitBox
@onready var trigger_shape: CollisionShape2D = $Trigger/CollisionShape2D
@onready var main_collider: CollisionShape2D = $CollisionShape2D

@export var MAX_HEALTH: int = 100
@export var SPEED: float = 85.0
@export var attack_cooldown: float = 1.0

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

	# Kejar player jika sedang tidak menyerang
	if not is_attacking and is_instance_valid(Global.Player):
		var dir := global_position.direction_to(Global.Player.global_position)
		velocity = dir * SPEED
		anim.flip_h = dir.x < 0
		move_and_slide()
	else:
		velocity = Vector2.ZERO

# Dipanggil oleh Boss saat men-spawn slime dari pool
func setup(start_pos: Vector2) -> void:
	global_position = start_pos
	health = MAX_HEALTH
	is_active = true
	is_attacking = false
	is_dead = false
	player_in_trigger = false
	cooldown_timer = 0.0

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
	if health <= 0:
		die()
	else:
		# Feedback animasi hurt singkat jika tidak sedang menyerang
		if not is_attacking:
			anim.play(AnimName.HURT)
			await anim.animation_finished
			if is_active and not is_dead and not is_attacking:
				anim.play(AnimName.DEFAULT)

func die() -> void:
	is_dead = true
	is_attacking = false
	velocity = Vector2.ZERO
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
