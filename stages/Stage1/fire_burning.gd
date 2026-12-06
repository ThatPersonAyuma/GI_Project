extends AnimatedSprite2D

@onready var area: CollisionShape2D = $Area2D/CollisionShape2D

@export var speed: float = 350.0
@export var max_lifetime: float = 3.0

var direction_deg: float = 0.0
var velocity_dir: Vector2 = Vector2.RIGHT
var life_timer: float = 0.0
var is_active: bool = false

func _ready() -> void:
	# Pastikan fireball mati/nonaktif saat pertama kali di-instance
	end()

func _physics_process(delta: float) -> void:
	if not is_active:
		return
		
	# Gerakkan fireball
	global_position += velocity_dir * speed * delta
	
	# Hitung durasi hidup agar tidak terbang selamanya jika meleset
	life_timer -= delta
	if life_timer <= 0.0:
		end()

# Panggil fungsi ini dari Boss saat menembak (direction dalam derajat)
func setup(start_pos: Vector2, deg: float, custom_speed: float = -1.0) -> void:
	global_position = start_pos
	direction_deg = deg
	
	# Konversi derajat ke Vector2 arah & putar visual sprite
	var rad := deg_to_rad(direction_deg)
	velocity_dir = Vector2.from_angle(rad)
	rotation = rad
	
	if custom_speed > 0.0:
		speed = custom_speed
		
	life_timer = max_lifetime
	is_active = true
	visible = true
	
	# Aktifkan kembali hitbox secara aman (deferred)
	area.set_deferred("disabled", false)
	play("default") # Sesuaikan dengan nama animasi fireball di SpriteFrames

func end() -> void:
	is_active = false
	visible = false
	stop()
	# Matikan hitbox agar tidak melukai player saat sedang disembunyikan
	area.set_deferred("disabled", true)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if not is_active:
		return
		
	if body == Global.Player:
		body.take_damage(Global.BOSS_CONFIG.DMG_FIRE_BALL)
		end()
	elif body is TileMapLayer or body is StaticBody2D:
		# Hancurkan/sembunyikan fireball jika menabrak tembok/arena
		end()
