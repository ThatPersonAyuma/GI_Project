extends State
@onready var boss : CharacterBody2D= $"../.."
@export_group("Wander")
@export var wander_radius := 0.7
@export var wander_interval := Vector2(1.0, 3.0)
@export var wander_weight := 0.7

@export_group("Steering")
@export var flee_weight := 1.5
@export var avoidance_weight := 3.0
@export var look_ahead := 100.0
@export var feeler_angle := 35.0

@export_group("Escape")
@export var escape_enter_distance := 100.0
@export var escape_exit_distance := 150.0
@export var escape_speed_multiplier := 1.5

@export_group("Stamina")
@export var max_stamina := 100.0
@export var stamina_drain := 35.0
@export var stamina_regen := 20.0
@export_range(0.0, 1.0) var stamina_recovery_threshold := 0.35

var stamina := 100.0
var is_escaping := false
var boost_locked := false

var phase=1
var wander_direction: Vector2 = Vector2.ZERO
var wander_timer: float = 0.0
var think_timer: float = 0.0
# Hindari static jika bergantung pada data dinamis dari Autoload Global
var available_states: Array[Global.TransitionOption] = []
func _ready() -> void:
	available_states = [
		#Global.TransitionOption.new("Range", Global.get_idx("Range")),
		#Global.TransitionOption.new("Jump", Global.get_idx("Jump")),
		Global.TransitionOption.new("Melee", Global.get_idx("Melee")),
		#Global.TransitionOption.new("Spawn", Global.get_idx("Spawn")),
		#Global.TransitionOption.new("Spit", Global.get_idx("Spit")),
	]
func enter() -> void:
	print("From Wander")
	# Beri jeda sebelum boss memutuskan serangan berikutnya (agar wandering terlihat)
	think_timer = randf_range(1.0, 2.0)
	wander_timer = 0.0 # Langsung tentukan arah jalan saat masuk state

func update(delta: float):
	think_timer -= delta
	if think_timer <= 0.0:
		thinking()
		# Reset timer jika keputusan gagal / tetap di state ini
		think_timer = 0.5
	
func physics_update(delta: float):
	#print("FIsik")
	wandering(delta)
	
func exit():
	boss.velocity = Vector2.ZERO

func thinking():
	var boss_hp_pct = boss.get_hp_percentage()
	if boss_hp_pct < 30.0:
		phase = 2
		# Kamu bisa memfilter available_states khusus phase 2 di sini

	var next = boss.decide_next(available_states)
	print("Next State: ", next)
	print()
	
	# Pastikan tidak transisi ke state yang sedang aktif (misal nama state ini "Idle" / "Wander")
	if next != null and next != name:
		transition(next)

func wandering(delta: float) -> void:
	wander_timer -= delta

	# Update wander direction periodically
	if wander_timer <= 0.0:
		var random_dir := Vector2.from_angle(randf_range(-PI, PI))

		wander_direction = (
			wander_direction + random_dir * wander_radius
		).normalized()

		wander_timer = randf_range(
			wander_interval.x,
			wander_interval.y
		)

	var pos := boss.global_position
	var player_pos := Global.Player.global_position

	var distance := pos.distance_to(player_pos)

	# 1. Flee steering
	var away := (pos - player_pos).normalized()

	# 2. Obstacle avoidance
	var current_dir := boss.velocity.normalized()

	if current_dir.is_zero_approx():
		current_dir = away

	var avoidance := get_obstacle_avoidance(current_dir)
	var wall_detected := avoidance.length_squared() > 0.01

	# 3. Update escape state with hysteresis
	if not is_escaping:
		if distance < escape_enter_distance and wall_detected:
			is_escaping = true
	else:
		if distance > escape_exit_distance or not wall_detected:
			is_escaping = false

	# 4. Stamina management
	var boosting := false

	if stamina <= 0.0:
		boost_locked = true

	if stamina >= max_stamina * stamina_recovery_threshold:
		boost_locked = false

	if is_escaping and not boost_locked and stamina > 0.0:
		boosting = true
		stamina = maxf(0.0, stamina - stamina_drain * delta)
	else:
		stamina = minf(
			max_stamina,
			stamina + stamina_regen * delta
		)

	# 5. Steering combination
	var steering := Vector2.ZERO

	if is_escaping and wall_detected:
		steering = get_escape_direction(avoidance, away)
	else:
		steering = (
			away * flee_weight +
			wander_direction * wander_weight +
			avoidance * avoidance_weight
		)

	if steering.length_squared() > 0.001:
		steering = steering.normalized()

	# 6. Dynamic movement speed
	var speed = boss.WALK_SPEED

	if boosting:
		speed *= escape_speed_multiplier

	boss.velocity = steering * speed
	boss.move_and_slide()


func get_escape_direction(
	avoidance: Vector2,
	away: Vector2
) -> Vector2:
	var normal := avoidance.normalized()

	# Two possible directions along the wall
	var tangent_left := Vector2(-normal.y, normal.x)
	var tangent_right := -tangent_left

	# Prefer the direction that also moves away from player
	var tangent := tangent_left

	if tangent_right.dot(away) > tangent_left.dot(away):
		tangent = tangent_right

	# Combine wall avoidance and tangential movement
	return (
		normal * 1.5 +
		tangent * 1.0 +
		away * 0.5
	).normalized()

func get_obstacle_avoidance(direction: Vector2) -> Vector2:
	var space := boss.get_world_2d().direct_space_state
	var origin := boss.global_position

	var angles := [
		0.0,
		-feeler_angle,
		feeler_angle,
		-feeler_angle * 2.0,
		feeler_angle * 2.0
	]

	var weights := [1.5, 1.0, 1.0, 0.6, 0.6]

	var avoidance := Vector2.ZERO

	for i in range(angles.size()):
		var ray_dir := direction.rotated(
			deg_to_rad(angles[i])
		)

		var endpoint := origin + ray_dir * look_ahead

		var query := PhysicsRayQueryParameters2D.create(
			origin,
			endpoint,
			boss.collision_mask,
			[boss.get_rid(), Global.Player.get_rid()]
		)

		var hit := space.intersect_ray(query)

		if not hit.is_empty():
			var distance := origin.distance_to(hit.position)

			var strength := 1.0 - clampf(
				distance / look_ahead,
				0.0,
				1.0
			)

			avoidance += (
				hit.normal * strength * weights[i]
			)

	return avoidance

#extends State
#@onready var boss := $"../.."
#
#var phase=1
#var wander_direction: Vector2 = Vector2.ZERO
#var wander_timer: float = 0.0
#var think_timer: float = 0.0
#
#@export_group("Wander")
#@export var wander_radius := 0.7
#@export var wander_interval := Vector2(1.0, 3.0)
#
#@export_group("Steering")
#@export var flee_weight := 1.5
#@export var wander_weight := 0.7
#@export var avoidance_weight := 3.0
#@export var look_ahead := 80.0
#@export var feeler_angle := 35.0
#
## Hindari static jika bergantung pada data dinamis dari Autoload Global
#var available_states: Array[Global.TransitionOption] = []
#func _ready() -> void:
	#available_states = [
		##Global.TransitionOption.new("Range", Global.get_idx("Range")),
		##Global.TransitionOption.new("Jump", Global.get_idx("Jump")),
		#Global.TransitionOption.new("Melee", Global.get_idx("Melee")),
		##Global.TransitionOption.new("Spawn", Global.get_idx("Spawn")),
		##Global.TransitionOption.new("Spit", Global.get_idx("Spit")),
	#]
#func enter() -> void:
	#print("From Wander")
	## Beri jeda sebelum boss memutuskan serangan berikutnya (agar wandering terlihat)
	#think_timer = randf_range(1.0, 2.0)
	#wander_timer = 0.0 # Langsung tentukan arah jalan saat masuk state
#
#func update(delta: float):
	#think_timer -= delta
	#if think_timer <= 0.0:
		#thinking()
		## Reset timer jika keputusan gagal / tetap di state ini
		#think_timer = 0.5
	#
#func physics_update(delta: float):
	##print("FIsik")
	#wandering(delta)
	#
#func exit():
	#boss.velocity = Vector2.ZERO
#
#func thinking():
	#var boss_hp_pct = boss.get_hp_percentage()
	#if boss_hp_pct < 30.0:
		#phase = 2
		## Kamu bisa memfilter available_states khusus phase 2 di sini
#
	#var next = boss.decide_next(available_states)
	#print("Next State: ", next)
	#print()
	#
	## Pastikan tidak transisi ke state yang sedang aktif (misal nama state ini "Idle" / "Wander")
	#if next != null and next != name:
		#transition(next)
#
#func wandering(delta: float) -> void:
	#wander_timer -= delta
#
	#if wander_timer <= 0.0:
		#var random_dir := Vector2.from_angle(randf_range(-PI, PI))
		#wander_direction = random_dir
		#wander_timer = randf_range(
			#wander_interval.x,
			#wander_interval.y
		#)
#
	## 1. Flee behavior
	#var away = boss.global_position - Global.Player.global_position
	#away = away.normalized()
#
	## 2. Obstacle avoidance
	#var current_dir = boss.velocity.normalized()
	#if current_dir == Vector2.ZERO:
		#current_dir = away
#
	#var avoidance := get_obstacle_avoidance(current_dir)
#
	#var steering := Vector2.ZERO
#
	## Boundary avoidance memiliki prioritas tertinggi
	#if avoidance.length_squared() > 0.01:
		#steering = avoidance.normalized()
	#else:
		#steering = (
			#away * flee_weight +
			#wander_direction * wander_weight
		#).normalized()
#
	#boss.velocity = steering * boss.WALK_SPEED
	#boss.move_and_slide()
#
#
#func get_obstacle_avoidance(direction: Vector2) -> Vector2:
	#var space = boss.get_world_2d().direct_space_state
	#var origin = boss.global_position
#
	#var angles := [0.0, -feeler_angle, feeler_angle]
	#var avoidance := Vector2.ZERO
#
	#for angle in angles:
		#var ray_dir := direction.rotated(deg_to_rad(angle))
		#var endpoint = origin + ray_dir * look_ahead
#
		#var query := PhysicsRayQueryParameters2D.create(
			#origin,
			#endpoint,
			#boss.collision_mask,
			#[boss.get_rid()]
		#)
#
		#var hit = space.intersect_ray(query)
#
		#if not hit.is_empty():
			#var distance = origin.distance_to(hit.position)
			#var strength := 1.0 - clampf(
				#distance / look_ahead,
				#0.0,
				#1.0
			#)
#
			#avoidance += hit.normal * strength
#
	#return avoidance
