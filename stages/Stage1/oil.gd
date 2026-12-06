extends Area2D

signal finished

var is_active := false
var is_burning := false
var duration := 6.0

@onready var red_circle: TextureRect = $Node/TextureRect
@onready var fires := $Node.get_children()
@onready var oil_sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var damage_every_s := 1.0
@export var warning_duration := 0.5
@export var unlit_lifetime := 12.0 # Durasi maksimal genangan sebelum hilang jika tidak dibakar

var player_in := false
var damage_elapsed := 0.0
var burn_timer: Timer
var warning_timer: Timer

func _ready() -> void:
	for fire in fires:
		if fire is AnimatedSprite2D:
			fire.speed_scale = randf_range(0.85, 1.15)
			fire.play("default")
		fire.visible = false

	duration = Global.BOSS_CONFIG.DUR_OIL

	# Buat burn_timer sekali di _ready
	burn_timer = Timer.new()
	burn_timer.one_shot = true
	burn_timer.timeout.connect(_on_timer_end)
	add_child(burn_timer)

	# Buat warning_timer sekali di _ready
	warning_timer = Timer.new()
	warning_timer.one_shot = true
	warning_timer.wait_time = warning_duration
	warning_timer.timeout.connect(_on_warning_end)
	add_child(warning_timer)

	# Mulai dalam keadaan nonaktif di dalam pool
	end()

func _process(delta: float) -> void:
	if not is_active or not is_burning or not player_in:
		return

	damage_elapsed += delta

	if damage_elapsed >= damage_every_s:
		var multiply := floori(damage_elapsed / damage_every_s)
		damage_elapsed -= damage_every_s * multiply

		if is_instance_valid(Global.Player):
			Global.Player.take_damage(
				multiply * Global.BOSS_CONFIG.DMG_OIL_BURNING
			)

func setup(start_pos: Vector2) -> void:
	reset()
	# Langsung kunci is_active = true agar tidak diambil ulang oleh pool saat fase warning
	is_active = true
	global_position = start_pos
	
	# Tampilkan root node agar red_circle terlihat, tapi matikan collision & oil_sprite dulu
	visible = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_process(false)
	
	show_red_circle(1.0)
	warning_timer.start(warning_duration)

func _on_warning_end() -> void:
	if not is_active:
		return
	red_circle.visible = false
	start()

func show_red_circle(opacity: float) -> void:
	red_circle.visible = true
	red_circle.modulate.a = clampf(opacity, 0.0, 1.0)

func start() -> void:
	is_active = true
	visible = true
	
	oil_sprite.visible = true
	oil_sprite.play("default")
	
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	set_process(true)
	
	# Mulai hitung mundur umur genangan minyak (sebelum dibakar)
	burn_timer.start(unlit_lifetime)

func set_on_fire() -> void:
	if not is_active or not monitoring:
		return
		
	if is_burning:
		burn_timer.start(duration)
		return

	set_fire(true)
	show_red_circle(180.0 / 255.0)
	damage_elapsed = 0.0
	burn_timer.start(duration)

func set_fire(on_fire: bool) -> void:
	is_burning = on_fire
	for fire in fires:
		if fire == red_circle:
			continue
		fire.visible = on_fire

func reset() -> void:
	warning_timer.stop()
	burn_timer.stop()
	damage_elapsed = 0.0
	player_in = false
	
	red_circle.visible = false
	oil_sprite.visible = false
	oil_sprite.stop()
	
	set_fire(false)

func _on_timer_end() -> void:
	end()

func _on_body_entered(body: Node2D) -> void:
	if not is_active:
		return
	if body == Global.Player:
		player_in = true
		body.apply_slow(self, Global.BOSS_CONFIG.VAL_SLOW_OIL) # Misal 0.4 (40%)

func _on_body_exited(body: Node2D) -> void:
	if body == Global.Player:
		player_in = false
		body.remove_slow(self)

func end() -> void:
	# Pastikan slow dicabut jika minyak hilang saat player masih berdiri di atasnya
	if player_in and is_instance_valid(Global.Player):
		Global.Player.remove_slow(self)
		
	reset()
	is_active = false
	visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_process(false)
	finished.emit()
	
