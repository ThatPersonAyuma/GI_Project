extends CharacterBody2D

signal finished

@export_group("Configuration")
@export var MAX_HEALTH: int = 1
@export var EXPLOSION_DURATION: float = 1.25
@export var CHASE_DURATION: float = 5.0
@export var CHASE_SPEED: float = 150.0

@export_group("Steering")
@export var separation_radius: float = 40.0
@export var separation_weight: float = 2.5

const MOB_GROUP := &"mobs"

@export_group("References")
@onready var animate_sprite: AnimatedSprite2D = $AnimatedSprite2D2
@onready var hitbox: Area2D = $HitBox
@onready var hurtbox: CollisionShape2D = $CollisionShape2D
@onready var progress_bar: ProgressBar = $ProgressBar
static var audio = preload("res://assets/audios/explosion.mp3")
class ANIMATION_NAME:
	static var DEFAULT = "default"
	static var EXPLOSION = "explosion"

var health: int
var player_damaged := false

var chase := false
var is_exploding := false
var is_active := false

var chase_timer: Timer
var explosion_timer: Timer

func _ready() -> void:
	CHASE_DURATION = Global.BOSS_CONFIG.DUR_EXPLO_CHASE
	health = MAX_HEALTH

	# Chase timer
	chase_timer = Timer.new()
	chase_timer.one_shot = true
	chase_timer.timeout.connect(explode)
	add_child(chase_timer)

	# Explosion timer
	explosion_timer = Timer.new()
	explosion_timer.one_shot = true
	explosion_timer.wait_time = EXPLOSION_DURATION
	explosion_timer.timeout.connect(restart)
	add_child(explosion_timer)

	progress_bar.min_value = 0
	progress_bar.max_value = CHASE_DURATION
	progress_bar.value = 0

	# Mulai dalam keadaan nonaktif di dalam pool
	restart()

# --------------------------------------------------
# PROCESS
# --------------------------------------------------

func _physics_process(delta: float) -> void:
	if chase and not is_exploding:
		chase_player(delta)

func _process(_delta: float) -> void:
	if chase:
		update_progress()

	if is_exploding:
		get_overlap()
		get_overlap_oil()

# --------------------------------------------------
# ACTIVATION & POOLING
# --------------------------------------------------

func set_active(value: bool) -> void:
	is_active = value
	visible = value

	set_process(value)
	set_physics_process(value)

	hitbox.set_deferred("monitoring", value and is_exploding)
	hurtbox.set_deferred("disabled", not value or is_exploding)

func setup(glob_pos: Vector2) -> void:
	spawn(glob_pos)

func spawn(glob_pos: Vector2) -> void:
	restart()
	global_position = glob_pos
	start()

func start() -> void:
	if is_active:
		return

	is_active = true
	visible = true
	progress_bar.visible = true

	health = MAX_HEALTH
	player_damaged = false
	is_exploding = false
	chase = true
	add_to_group(MOB_GROUP)

	animate_sprite.play(ANIMATION_NAME.DEFAULT)

	hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("disabled", false)

	progress_bar.max_value = CHASE_DURATION
	progress_bar.value = 0

	set_process(true)
	set_physics_process(true)

	chase_timer.start(CHASE_DURATION)

# --------------------------------------------------
# CHASE
# --------------------------------------------------

func chase_player(delta: float) -> void:
	if not is_instance_valid(Global.Player):
		return

	# Steering: seek ke player + separation supaya bomber tidak menumpuk dengan mob lain
	var desired := Steering.seek(global_position, Global.Player.global_position, CHASE_SPEED)
	desired += Steering.separation(self, MOB_GROUP, separation_radius) * CHASE_SPEED * separation_weight
	global_position += desired.limit_length(CHASE_SPEED) * delta

func update_progress() -> void:
	if chase_timer.is_stopped():
		return

	progress_bar.value = CHASE_DURATION - chase_timer.time_left

# --------------------------------------------------
# EXPLOSION
# --------------------------------------------------

func explode() -> void:
	if is_exploding or not is_active:
		return

	chase = false
	is_exploding = true
	player_damaged = false
	remove_from_group(MOB_GROUP)

	chase_timer.stop()

	hurtbox.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", true)
	progress_bar.visible = false
	Global.play_sfx(audio)
	animate_sprite.play(ANIMATION_NAME.EXPLOSION)
	explosion_timer.start(EXPLOSION_DURATION)

func get_overlap() -> void:
	if player_damaged:
		return

	for overlap in hitbox.get_overlapping_bodies():
		if overlap == Global.Player:
			damage_player()
			break

func get_overlap_oil() -> void:
	for overlap in hitbox.get_overlapping_areas():
		if overlap.has_method("set_on_fire"):
			overlap.set_on_fire()


func damage_player() -> void:
	if player_damaged or not is_instance_valid(Global.Player):
		return

	Global.Player.take_damage(Global.BOSS_CONFIG.DMG_EXPLOSION)
	player_damaged = true

# --------------------------------------------------
# HEALTH
# --------------------------------------------------

func take_damage(dmg: int) -> void:
	if dmg <= 0 or not is_active or is_exploding:
		return

	health -= dmg
	if health <= 0:
		explode()

# --------------------------------------------------
# RESET
# --------------------------------------------------

func restart() -> void:
	chase_timer.stop()
	explosion_timer.stop()

	chase = false
	is_exploding = false
	player_damaged = false
	remove_from_group(MOB_GROUP)

	health = MAX_HEALTH

	hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("disabled", true)

	progress_bar.value = 0

	animate_sprite.stop()
	animate_sprite.play(ANIMATION_NAME.DEFAULT)

	set_active(false)
	finished.emit()

# --------------------------------------------------
# SIGNALS
# --------------------------------------------------

func _on_trigger_area_body_entered(body: Node2D) -> void:
	if is_active and body == Global.Player:
		explode()

func _on_hit_box_body_entered(body: Node2D) -> void:
	if is_exploding and body == Global.Player:
		damage_player()
