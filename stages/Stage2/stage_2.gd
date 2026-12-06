extends Node2D

const MELEE_IMPACT_FRAME := 4
const MELEE_DAMAGE := 9

@onready var mc = $MC
@onready var boss = $Boss2
@onready var sprite: AnimatedSprite2D = $MC/AnimatedSprite2D
@onready var melee_shape: CollisionShape2D = $MC/MeleeArea/CollisionShape2D
@onready var camera: Camera2D = $Camera2D
var melee_resolved := false

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

func _fit_camera() -> void:
	var viewport_size := get_viewport_rect().size
	camera.zoom = Vector2.ONE * minf(viewport_size.x / 960.0, viewport_size.y / 700.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()

func _physics_process(_delta: float) -> void:
	var health := maxi(0, int(mc.health))
	var finished: bool = health <= 0 or boss.boss_hp <= 0
	if finished:
		mc.can_move = false
		$HUD/Result.text = "MITRO KALAH" if boss.boss_hp <= 0 else "PEMAIN KALAH"
	$HUD/Result.visible = finished
	var attack_name: String = boss.ACTION_NAMES[boss.action] if boss.action >= 0 else "Bersiap"
	if boss.fsm.current_state.name == &"Recovery":
		attack_name = "Celah serang"
	$HUD/Health.text = "HP %d     MITRO %d     |     %s" % [health, boss.boss_hp, attack_name]
	$HUD/Status.text = "%s   |   Bersih %d/%d ronde   |   Update %d   |   Reward %.2f" % [boss.state, boss.recent_rounds.count(true), boss.recent_rounds.size(), boss.updates, boss.last_reward]
	if not finished:
		_check_melee_hit()

func _check_melee_hit() -> void:
	# Read the hitbox after the MC's directional AnimationPlayer track has applied.
	if not mc.action_playing or not String(sprite.animation).begins_with("melee_") or sprite.frame < MELEE_IMPACT_FRAME:
		melee_resolved = false
		return
	if melee_resolved:
		return

	melee_resolved = true
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = melee_shape.shape
	query.transform = melee_shape.global_transform
	query.collision_mask = boss.collision_layer
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider == boss:
			boss.take_damage(MELEE_DAMAGE)
			break
