extends Area2D

@onready var area: CollisionShape2D = $CollisionShape2D
@onready var sprite := $AnimatedSprite2D
@export var speed: float = 350.0
@export var max_lifetime: float = 3.0
static var audio = preload("res://assets/audios/fireball.mp3")
var direction_deg: float = 0.0
var velocity_dir: Vector2 = Vector2.RIGHT
var life_timer: float = 0.0
var is_active: bool = false
# Tambahkan di bagian atas fire_ball.gd
signal finished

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
	rotation = rad - deg_to_rad(90.0)
	
	if custom_speed > 0.0:
		speed = custom_speed
		
	life_timer = max_lifetime
	is_active = true
	visible = true
	
	# Aktifkan kembali hitbox secara aman (deferred)
	area.set_deferred("disabled", false)
	call_deferred("check_current")
	sprite.play("default") # Sesuaikan dengan nama animasi fireball di SpriteFrames

func check_current():
	var overlaps = get_overlapping_bodies()
	for overlap in overlaps:
		if (overlap == Global.Player):
			overlap.take_damage(Global.BOSS_CONFIG.DMG_FIRE_BALL)
			end()
			break

	

# Ubah fungsi end() menjadi:
func end() -> void:
	Global.play_sfx(audio)
	is_active = false
	visible = false
	sprite.stop()
	area.set_deferred("disabled", true)
	finished.emit() # Beri tahu Boss bahwa 1 slot peluru sudah kosong kembali


func _on_body_entered(body: Node2D) -> void:
	print("detected")
	if not is_active:
		return
		
	if body == Global.Player:
		body.take_damage(Global.BOSS_CONFIG.DMG_FIRE_BALL)
		end()
	elif body is TileMapLayer or body is StaticBody2D:
		# Hancurkan/sembunyikan fireball jika menabrak tembok/arena
		end()
