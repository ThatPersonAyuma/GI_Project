extends Node

var Player: CharacterBody2D = null
signal boss_health_change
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
	static var DMG_FIRE_BALL = 10
	static var DMG_OIL_BURNING = 3
	static var DUR_OIL = 6 
	static var DMG_EXPLOSION = 13
	static var DUR_EXPLO_CHASE = 6
	static var NUM_FIREBALL = 6
	static var DMG_BLUE_SLIME = 3
	static var NUM_OIL = 3
	static var VAL_SLOW_OIL = 0.2
	static var DMG_JUMP = 13
signal CHASING(idx: int)
static func aim_smart(boss, prediction_weight: float = 1.0):
	if not is_instance_valid(Global.Player):
		return null

	var player_pos: Vector2 = Global.Player.global_position
	var player_vel: Vector2 = Global.Player.velocity
	var distance: float = boss.global_position.distance_to(player_pos)
	
	# Saakin jauh jaraknya, semakin besar waktu antisipasinya (maksimal 0.5 detik)
	var lead_time: float = clamp(distance / 800.0, 0.1, 0.5)
	
	# Hitung offset prediksi dan batasi maksimal sejauh 120 pixel agar tidak terlalu ekstrem
	var lead_offset: Vector2 = (player_vel * lead_time * prediction_weight).limit_length(120.0)
	var predicted_pos: Vector2 = player_pos + lead_offset
	
	return predicted_pos

signal mc_health_change(current_amount: float)
signal mc_energy_change(current_amount: float)

signal mc_loaded

signal boss_stage_configured(stage_id, mods)

var stage_modifiers: Dictionary = {}

func configure_stage(stage_id: int, mods: Dictionary) -> void:
	var filename: String
	match stage_id:
		1:
			filename = "res://stages/Stage1/stage_1.tscn"
		2:
			filename = "res://stages/Stage2/stage_2.tscn"
		3:
			filename = "res://stages/Stage3/stage_3.tscn"
		_:
			return

	var previous_modifiers := stage_modifiers
	stage_modifiers = mods.duplicate(true)

	var error := get_tree().change_scene_to_file(filename)
	if error != OK:
		stage_modifiers = previous_modifiers
		push_error("Gagal membuka stage %d (%d)" % [stage_id, error])
		return

# Audio Players
var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

# Settings
var music_volume := 0.8
var sfx_volume := 1.0
var running_scene = false
const PAUSE_MENU = preload("res://stages/HUD/pause.tscn")

var pause_menu: CanvasLayer

func _ready():
	boss_stage_configured.connect(configure_stage)
	pause_menu = PAUSE_MENU.instantiate()
	get_tree().root.add_child.call_deferred(pause_menu)
	pause_menu.hide()

	music_player = AudioStreamPlayer.new()
	sfx_player = AudioStreamPlayer.new()

	add_child(music_player)
	add_child(sfx_player)

	music_player.bus = "Music"
	sfx_player.bus = "SFX"
	Dialogic.timeline_ended.connect(_on_timeline_ended)


# =========================
# MUSIC
# =========================

func play_music(stream: AudioStream, fade_duration := 0.5) -> void:
	if music_player.stream == stream and music_player.playing:
		return

	if music_player.playing:
		if fade_duration > 0:
			var tween = create_tween()
			tween.tween_property(
				music_player,
				"volume_db",
				-40.0,
				fade_duration
			)
			await tween.finished

	music_player.stream = stream
	music_player.volume_db = linear_to_db(music_volume)
	music_player.play()

	if fade_duration > 0:
		music_player.volume_db = -40.0
		var tween = create_tween()
		tween.tween_property(
			music_player,
			"volume_db",
			linear_to_db(music_volume),
			fade_duration
		)


func stop_music(fade_duration := 0.5) -> void:
	if not music_player.playing:
		return

	if fade_duration > 0:
		var tween = create_tween()
		tween.tween_property(music_player, "volume_db", -40.0, fade_duration)
		await tween.finished

	music_player.stop()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	music_player.volume_db = linear_to_db(music_volume) if music_volume > 0 else -80.0


# =========================
# SFX
# =========================

func play_sfx(stream: AudioStream, volume := 1.0) -> void:
	sfx_player.stream = stream
	sfx_player.volume_db = linear_to_db(clampf(volume, 0.0, 1.0))
	sfx_player.play()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)


# Timeline -> Scene tujuan
var cutscene_routes: Dictionary = {
	"boss1": "res://characters/Boss1/boss_1.tscn",
	"boss2": "res://characters/Boss2/boss_2.tscn",
	"boss3": "res://characters/Boss3/boss_3.tscn"
}

var active_cutscene: String = ""


func play_cutscene(cutscene_id: String) -> void:
	if not cutscene_routes.has(cutscene_id):
		push_warning("Cutscene tidak ditemukan: " + cutscene_id)
		return

	active_cutscene = cutscene_id

	var timeline_path := "res://dialogic/timelines/%s.dtl" % cutscene_id
	Dialogic.start(timeline_path)

static var current_scene = ""
func _on_timeline_ended() -> void:
	running_scene = false
	print("Current scene: ", current_scene)
	match current_scene:
		"start_boss_stage_1":
			PrestageEvaluator.emit_stage_modifiers(1)
		"start_boss_stage_2":
			PrestageEvaluator.emit_stage_modifiers(2)
		"start_boss_stage_3":
			PrestageEvaluator.emit_stage_modifiers(3)
	current_scene = ""
	return
	#var next_scene: String = cutscene_routes.get(active_cutscene, "")
#
	#print("Cutscene selesai: ", active_cutscene)
	#if (next_scene==""):
		#return
	#active_cutscene = ""
#
	#if next_scene.is_empty():
		#return
#
	#get_tree().change_scene_to_file.call_deferred(next_scene)

func go_to(path: String):
	get_tree().change_scene_to_file(path)

func pause():
	pause_menu.open()
func unpause():
	pause_menu.close()
# Handle pause
