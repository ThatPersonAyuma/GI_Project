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
	EVADE=2,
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
		"Evade":
			return STATES.EVADE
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
