
extends Area2D

var is_burning := false
var duration := 6.0

@export var damage_every_s := 1.0

var player_in := false
var damage_elapsed := 0.0
var burn_timer: Timer

@onready var fires := $Node.get_children()


func _ready():
	visible = false
	monitoring = false

	for fire in fires:
		if (fire is AnimatedSprite2D):
			fire.sprite_frames = fires[0].sprite_frames
			fire.speed_scale = randf_range(0.85, 1.15)
			fire.play("default")
		fire.visible = false

	duration = Global.BOSS_CONFIG.DUR_OIL

	burn_timer = Timer.new()
	burn_timer.one_shot = true
	burn_timer.wait_time = duration
	burn_timer.timeout.connect(_on_timer_end)
	add_child(burn_timer)

	reset()


func _process(delta: float) -> void:
	if not is_burning or not player_in:
		return

	damage_elapsed += delta

	if damage_elapsed >= damage_every_s:
		var multiply := floori(damage_elapsed / damage_every_s)
		damage_elapsed -= damage_every_s * multiply

		if is_instance_valid(Global.Player):
			Global.Player.take_damage(
				multiply * Global.BOSS_CONFIG.DMG_OIL_BURNING
			)


func set_on_fire():
	if is_burning:
		burn_timer.start(duration)
		return

	set_fire(true)
	damage_elapsed = 0.0
	burn_timer.start(duration)


func set_fire(on_fire: bool):
	is_burning = on_fire

	for fire in fires:
		fire.visible = on_fire


func reset():
	burn_timer.stop()
	damage_elapsed = 0.0
	player_in = false

	set_fire(false)


func start():
	reset()
	visible = true
	monitoring = true
	set_process(true)


func _on_timer_end():
	reset()
	monitoring = false
	visible = false
	set_process(false)


func _on_body_entered(body: Node2D) -> void:
	if body == Global.Player:
		player_in = true
		


func _on_body_exited(body: Node2D) -> void:
	if body == Global.Player:
		player_in = false
		
