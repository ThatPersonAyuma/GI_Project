extends State
@onready var boss := $"../.."
var available_states: Array[Global.TransitionOption] = []
var wander_timer: float = 0.0
var think_timer: float = 0.0
var noise := FastNoiseLite.new()
var time_passed: float = 0.0
func _ready() -> void:
	Global.CHASING.connect(stop_chasing)
	available_states = [
		#Global.TransitionOption.new("Melee", Global.get_idx("Melee")),
		#Global.TransitionOption.new("Jump", Global.get_idx("Jump")),
		#Global.TransitionOption.new("Range", Global.get_idx("Range")),
		#Global.TransitionOption.new("Spawn", Global.get_idx("Spawn")),
		#Global.TransitionOption.new("Spit", Global.get_idx("Spit")),
	]
	noise.seed = randi()
	noise.frequency = 0.5 # Makin besar makin sering berkelok
func enter():
	print("Entered Chase")
	pass
	#boss.anim_player.play("")

func update(delta: float):
	think_timer -= delta
	if think_timer <= 0.0:
		thinking()
		# Reset timer jika keputusan gagal / tetap di state ini
		think_timer = 0.4
	
func physics_update(delta: float):
	chasing_organic(delta)
	
func exit():
	pass



func chasing_organic(delta: float) -> void:
	if not is_instance_valid(Global.Player):
		return
		
	time_passed += delta
	var to_player: Vector2 = (Global.Player.global_position - boss.global_position).normalized()
	var distance: float = boss.global_position.distance_to(Global.Player.global_position)
	
	# Menghasilkan nilai halus antara -1.0 sampai 1.0 berdasarkan waktu
	var sway: float = noise.get_noise_1d(time_passed * 100.0)
	
	# Maksimal belokan 40 derajat, mengecil jika sudah dekat player
	var max_angle: float = deg_to_rad(40.0) * clamp(distance / 250.0, 0.1, 1.0)
	var final_dir: Vector2 = to_player.rotated(sway * max_angle)
	
	boss.velocity = final_dir * boss.SPEED
	boss.move_and_slide()
func thinking():
	var next = boss.decide_next(available_states)
	
	# Pastikan tidak transisi ke state yang sedang aktif (misal nama state ini "Idle" / "Wander")
	if next != null and next != name:
		transition(next)
	
func stop_chasing(idx):
	if (boss.chasing):
		var now: float = Time.get_unix_time_from_system()
		boss.ready_times[idx] = now + boss.COOLDOWN_DURATIONS[idx]
		transition(boss.chase_trans_name)
		boss.chasing = false
