extends Node2D

const ATTACK_COOLDOWN := 0.64
const ATTACK_COMMITMENT := 0.20

@onready var boss = get_parent()
@onready var player := position
var hp := 100
var energy := 100.0
var dash := 0.0
var dash_direction := Vector2.UP
var attack_cooldown := 0.0
var swing := 0.0
var dodges := 0
var running_time := 0.0

func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
		return
	if hp <= 0 or boss.boss_hp <= 0:
		return

	match event.physical_keycode:
		KEY_SPACE:
			if energy >= 24 and dash <= 0:
				var direction := _direction()
				if direction != Vector2.ZERO:
					dash_direction = direction
				dash = 0.18
				energy -= 24
				dodges += 1
		KEY_J:
			if attack_cooldown <= 0 and energy >= 15:
				energy -= 15
				attack_cooldown = ATTACK_COOLDOWN
				swing = ATTACK_COMMITMENT
				if player.distance_to(boss.mitro_position) <= 92:
					boss.take_damage(9)
					energy = minf(100, energy + 7)

func _direction() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()

func step(delta: float, arena: Rect2) -> bool:
	var direction := _direction()
	var running := Input.is_physical_key_pressed(KEY_SHIFT) and direction != Vector2.ZERO and energy > 1
	var velocity := direction * 190
	var dodging := dash > 0
	if dodging:
		velocity = dash_direction * 540
	elif swing > 0:
		velocity *= 0.4
	elif running:
		velocity *= 1.55
		energy -= 20 * delta
		running_time += delta
	else:
		energy = minf(100, energy + 26 * delta)

	player = (player + velocity * delta).clamp(arena.position + Vector2.ONE * 12, arena.end - Vector2.ONE * 12)
	dash = maxf(0, dash - delta)
	attack_cooldown = maxf(0, attack_cooldown - delta)
	swing = maxf(0, swing - delta)
	position = player
	$TargetSprite.modulate = Color("#aaf8de") if dash > 0 else Color.WHITE
	$SwingSprite.visible = swing > 0
	return dodging

