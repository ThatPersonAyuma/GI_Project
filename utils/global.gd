extends Node

var Player: CharacterBody2D = null

class TransitionOption:
	var state_name: String
	var idx: int
	func _init(state_name: String, idx: int) -> void:
		self.state_name =state_name
		self.idx = idx
		
enum STATES {
	ENTER=0,
	WANDER=1,
	DASH=2,
	RANGE=3,
	JUMP=4,
	MELEE=5,
	SPAWN=6,
	SPIT=7,
	PHASE_CHANGE=8,
	EXIT=9,
	CHASE=10,
}
static func get_idx(name: String):
	match name:
		"Enter":
			return STATES.ENTER
		"Wander":
			return STATES.WANDER
		"Dash":
			return STATES.DASH
		"Range":
			return STATES.RANGE
		"Jump":
			return STATES.JUMP
		"Melee":
			return STATES.MELEE
		"Spawn":
			return STATES.SPAWN
		"Spit":
			return STATES.SPIT
		"PhaseChange":
			return STATES.PHASE_CHANGE
		"Exit":
			return STATES.EXIT
		"Chase":
			return STATES.CHASE
class ANIM_NAMES:
	static var MELEE = "melee" 
	static var RANGE = "range" 
	static var JUMP = "jump" 
	static var SPAWN = "spawn" 
	static var SPIT = "spit" 
	static var DASH = "dash" 
	
class BOSS_CONFIG:
	static var DMG_FIRE_BALL = 20
	static var DMG_OIL_BURNING = 3
	static var DUR_OIL = 6 
	static var DMG_EXPLOSION = 30
	static var DUR_EXPLO_CHASE = 6
	static var NUM_FIREBALL = 6
	static var DMG_BLUE_SLIME = 10
	static var NUM_OIL = 3
	static var VAL_SLOW_OIL = 0.2
signal CHASING(idx: int)
static func aim_smart(boss, prediction_weight: float = 1.0):
	if not is_instance_valid(Global.Player):
		return null

	var player_pos: Vector2 = Global.Player.global_position
	var player_vel: Vector2 = Global.Player.velocity
	var distance: float = boss.global_position.distance_to(player_pos)
	
	# Semakin jauh jaraknya, semakin besar waktu antisipasinya (maksimal 0.5 detik)
	var lead_time: float = clamp(distance / 800.0, 0.1, 0.5)
	
	# Hitung offset prediksi dan batasi maksimal sejauh 120 pixel agar tidak terlalu ekstrem
	var lead_offset: Vector2 = (player_vel * lead_time * prediction_weight).limit_length(120.0)
	var predicted_pos: Vector2 = player_pos + lead_offset
	
	return predicted_pos

signal mc_health_change(current_amount: float)
signal mc_energy_change(current_amount: float)

signal mc_loaded

signal boss_stage_configured(stage_id, mods)

func configure_stage(stage_id,mods):
	if (stage_id>=1 and stage_id<=3):
		var filename = ""
		match  stage_id:
			1:
				filename = "res://stages/Stage1/stage_1.tscn"
			2:
				filename = "res://stages/Stage2/stage_2.tscn"
			3:
				filename = ""
		get_tree().change_scene_to_file(filename)
	
