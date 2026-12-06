extends State

@onready var boss := $"../.."
@onready var bullet_blueprint: PackedScene = preload("res://stages/Stage1/fire_ball.tscn")

var bullets: Array = []
var idx: int = -1

func _ready() -> void:
	idx = Global.get_idx("Range")
	
	# Inisialisasi Object Pool dan masukkan ke root/scene utama agar terpisah dari pergerakan Boss
	var root_node := get_tree().current_scene
	for i in range(Global.BOSS_CONFIG.NUM_FIREBALL):
		var bullet = bullet_blueprint.instantiate()
		bullets.append(bullet)
		# Hubungkan sinyal saat peluru selesai/hilang untuk membuka kembali status transisi
		bullet.tree_exiting.connect(_on_bullet_freed)
		
		root_node.add_child.call_deferred(bullet)

func enter() -> void:
	prepare()
	boss.anim_player.play(Global.ANIM_NAMES.RANGE)
	await boss.anim_player.animation_finished
	if get_parent().current_state != self:
		return
	transition("Wander")

func prepare() -> void:
	var available_bullet = _get_available_bullet()
	if available_bullet == null:
		return
		
	# Hitung arah dari Boss ke Player (atau gunakan Global.aim_smart(boss))
	var target_pos: Vector2 = Global.aim_smart(boss) if Global.has_method("aim_smart") else Global.Player.global_position
	var dir = boss.global_position.direction_to(target_pos)
	var deg := rad_to_deg(dir.angle())
	
	# Tembakkan fireball dari posisi boss saat ini
	available_bullet.setup(boss.global_position, deg)
	
	# Cek apakah masih ada peluru tersisa di pool; jika habis, kunci transisi ke Range
	_update_transition_availability()

func postpare() -> void:
	_update_transition_availability()

func update(delta: float) -> void:
	pass

func physics_update(delta: float) -> void:
	pass

func exit() -> void:
	postpare()

# --- Helper Functions untuk Pool ---

func _get_available_bullet():
	for b in bullets:
		if is_instance_valid(b) and not b.is_active:
			return b
	return null

func _update_transition_availability() -> void:
	if idx == -1:
		return
	# Boss hanya boleh masuk ke state Range jika minimal ada 1 fireball yang siap dipakai
	boss.CAN_TRANSTITION_TO[idx] = (_get_available_bullet() != null)

func _on_bullet_freed() -> void:
	# Bersihkan referensi jika scene berganti
	bullets = bullets.filter(func(b): return is_instance_valid(b))
