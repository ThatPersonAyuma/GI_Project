extends State
@onready var boss := $"../.."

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
		Global.TransitionOption.new("Chase", Global.get_idx("Chase")),
		#Global.TransitionOption.new("Spawn", Global.get_idx("Spawn")),
		#Global.TransitionOption.new("Spit", Global.get_idx("Spit")),
	]

#static var AVAILABLE_STATES = [
	## As for evade is trigger so it won't be here
	##Global.TransitionOption.new(
		##"Evade",
		##0.01
	##),
	#Global.TransitionOption.new(
		#"Range",
		#Global.get_idx("Range"),
	#),
	#Global.TransitionOption.new(
		#"Jump",
		#Global.get_idx("Jump")
	#),
	#Global.TransitionOption.new(
		#"Melee",
		#Global.get_idx("Melee")
	#),
	#Global.TransitionOption.new(
		#"Spawn",
		#Global.get_idx("Spawn")
	#),
	#Global.TransitionOption.new(
		#"Spit",
		#Global.get_idx("Spit")
	#),
#]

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
	
	# Pastikan tidak transisi ke state yang sedang aktif (misal nama state ini "Idle" / "Wander")
	if next != null and next != name:
		transition(next)

func wandering(delta: float) -> void:
	wander_timer -= delta

	if wander_timer <= 0.0:
		var away = (boss.global_position - Global.Player.global_position).normalized()
		var random_dir := Vector2.from_angle(randf_range(-PI, PI))
		wander_direction = (away + random_dir * 0.5).normalized()
		wander_timer = randf_range(1.0, 3.0)
	boss.velocity = wander_direction * boss.WALK_SPEED
	boss.move_and_slide()
