extends Node2D

const SPEED := 420.0
const COLLISION_MASK := 11 # World geometry and enemy bodies.
@export var damage := 20
@export var max_distance := 420.0

var direction := Vector2.ZERO
var distance_left := 0.0
var shooter: Node

func launch(origin: Vector2, aim: Vector2, player: Node = null) -> void:
	shooter = player
	global_position = origin
	direction = aim.normalized()
	global_rotation = direction.angle()
	distance_left = max_distance

func _physics_process(delta: float) -> void:
	var distance := minf(SPEED * delta, distance_left)
	var next_position := global_position + direction * distance
	var ray := PhysicsRayQueryParameters2D.create(global_position, next_position, COLLISION_MASK)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var body: Object = hit.collider
		if is_instance_valid(shooter):
			if shooter.deal_attack_damage(body, damage):
				shooter.restore_attack_energy()
		elif body.has_method("take_damage"):
			body.take_damage(damage)
		queue_free()
		return

	global_position = next_position
	distance_left -= distance
	if distance_left <= 0.0:
		queue_free()
