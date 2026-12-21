extends Node

signal boss_health_change
signal CHASING(idx: int)
signal mc_health_change(current_amount: float)
signal mc_energy_change(current_amount: float)
signal mc_loaded
signal boss_stage_configured(stage_id, mods)

const MUSIC_ENABLED := false

class TransitionOption:
	var state_name: String
	var idx: int

	func _init(state_name: String, idx: int) -> void:
		self.state_name = state_name
		self.idx = idx

enum STATES {
	ENTER = 0,
	WANDER = 1,
	DASH = 2,
	RANGE = 3,
	JUMP = 4,
	MELEE = 5,
	SPAWN = 6,
	SPIT = 7,
	PHASE_CHANGE = 8,
	EXIT = 9,
	CHASE = 10,
}

static func get_idx(name: String) -> int:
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
		_:
			return -1

class ANIM_NAMES:
	static var MELEE := "melee"
	static var RANGE := "range"
	static var JUMP := "jump"
	static var SPAWN := "spawn"
	static var SPIT := "spit"
	static var DASH := "dash"

class BOSS_CONFIG:
	static var DMG_FIRE_BALL := 10
	static var DMG_OIL_BURNING := 3
	static var DUR_OIL := 6
	static var DMG_EXPLOSION := 13
	static var DUR_EXPLO_CHASE := 6
	static var NUM_FIREBALL := 6
	static var DMG_BLUE_SLIME := 3
	static var NUM_OIL := 3
	static var VAL_SLOW_OIL := 0.2
	static var DMG_JUMP := 13

static func aim_smart(boss, prediction_weight: float = 1.0):
	if not is_instance_valid(Global.Player) or not is_instance_valid(boss):
		return null

	var player_pos: Vector2 = Global.Player.global_position
	var player_vel: Vector2 = Global.Player.velocity
	var distance: float = boss.global_position.distance_to(player_pos)

	# Semakin jauh jaraknya, semakin besar waktu antisipasinya (maksimal 0.5 detik)
	var lead_time: float = clampf(distance / 800.0, 0.1, 0.5)

	# Hitung offset prediksi dan batasi maksimal sejauh 120 pixel agar tidak terlalu ekstrem
	var lead_offset: Vector2 = (player_vel * lead_time * prediction_weight).limit_length(120.0)
	return player_pos + lead_offset


# =========================
# STATE & STAGE ROUTING
# =========================

var Player: CharacterBody2D = null
var stage_modifiers: Dictionary = {}
var running_scene := false
static var current_scene := ""

const PAUSE_MENU := preload("res://stages/HUD/pause.tscn")
const BUS_LAYOUT_PATH := "res://default_bus_layout.tres"
var pause_menu: CanvasLayer

var cutscene_routes: Dictionary = {
	"boss1": "res://characters/Boss1/boss_1.tscn",
	"boss2": "res://characters/Boss2/boss_2.tscn",
	"boss3": "res://characters/Boss3/boss_3.tscn"
}
var active_cutscene: String = ""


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

	_kill_music_tween()

	var error := _safe_change_scene(filename)
	if error != OK:
		stage_modifiers = previous_modifiers


func play_cutscene(cutscene_id: String) -> void:
	if not cutscene_routes.has(cutscene_id):
		return

	active_cutscene = cutscene_id
	var timeline_path := "res://dialogic/timelines/%s.dtl" % cutscene_id
	if Dialogic:
		Dialogic.start(timeline_path)


func _on_timeline_ended() -> void:
	running_scene = false
	PrestageEvaluator.boss_debuf = false
	match current_scene:
		"start_boss_stage_1":
			PrestageEvaluator.emit_stage_modifiers(1)
		"start_boss_stage_2":
			PrestageEvaluator.emit_stage_modifiers(2)
		"start_boss_stage_3":
			PrestageEvaluator.emit_stage_modifiers(3)
		"start_bonus_stage_3":
			go_to("res://stages/Run N Avoid/run_n_avoid.tscn")
	current_scene = ""


func go_to(path: String) -> void:
	_safe_change_scene(path)


func _safe_change_scene(path: String) -> Error:
	if path.is_empty() or not is_inside_tree():
		return ERR_UNCONFIGURED
	if not ResourceLoader.exists(path):
		return ERR_FILE_NOT_FOUND
	return get_tree().change_scene_to_file(path)


func pause() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.open()


func unpause() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.close()


# =========================
# AUDIO (WEB-SAFE / MUSIC DISABLED)
# =========================

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var music_volume := 0.8
var sfx_volume := 1.0
var _audio_unlocked := false
var _music_tween: Tween = null
var _pending_music_stream: AudioStream = null
var _pending_music_fade := 0.5


func _ready() -> void:
	if not boss_stage_configured.is_connected(configure_stage):
		boss_stage_configured.connect(configure_stage)

	if get_tree():
		if not get_tree().scene_changed.is_connected(_on_scene_changed):
			get_tree().scene_changed.connect(_on_scene_changed)
		if not get_tree().node_added.is_connected(_on_tree_node_added):
			get_tree().node_added.connect(_on_tree_node_added)

	if PAUSE_MENU and get_tree() and is_instance_valid(get_tree().root):
		pause_menu = PAUSE_MENU.instantiate()
		if is_instance_valid(pause_menu):
			get_tree().root.add_child.call_deferred(pause_menu)
			if pause_menu.has_method("hide"):
				pause_menu.call_deferred("hide")

	_load_bus_layout_silent()

	if MUSIC_ENABLED:
		music_player = AudioStreamPlayer.new()
		add_child(music_player)

	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

	_sanitize_audio_system_silent()

	if Dialogic and not Dialogic.timeline_ended.is_connected(_on_timeline_ended):
		Dialogic.timeline_ended.connect(_on_timeline_ended)


func _load_bus_layout_silent() -> void:
	if OS.has_feature("web"):
		return
	if BUS_LAYOUT_PATH.is_empty() or not ResourceLoader.exists(BUS_LAYOUT_PATH):
		return

	var layout := ResourceLoader.load(BUS_LAYOUT_PATH)
	if layout is AudioBusLayout and AudioServer.bus_count > 0:
		AudioServer.set_bus_layout(layout)


func _on_scene_changed() -> void:
	_sanitize_audio_system_silent()
	call_deferred("_sanitize_audio_system_silent")


func _on_tree_node_added(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		_sanitize_single_audio_node(node)


func sanitize_audio_now() -> void:
	_sanitize_audio_system_silent()


func _is_bus_valid(bus_name: String) -> bool:
	if bus_name.is_empty() or AudioServer.bus_count <= 0:
		return false
	return AudioServer.get_bus_index(bus_name) >= 0


func _get_safe_bus_name(preferred: String = "") -> String:
	if AudioServer.bus_count <= 0:
		return ""
	if not OS.has_feature("web") and not preferred.is_empty() and AudioServer.get_bus_index(preferred) >= 0:
		return preferred
	if AudioServer.get_bus_index("Master") >= 0:
		return "Master"
	return AudioServer.get_bus_name(0)


func _sanitize_single_audio_node(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var safe_bus := _get_safe_bus_name(String(node.bus))
	if safe_bus.is_empty() or not _is_bus_valid(safe_bus):
		if node.playing:
			node.stop()
		return
	if String(node.bus) != safe_bus:
		node.bus = safe_bus


func _sanitize_audio_system_silent() -> void:
	if not is_inside_tree() or AudioServer.bus_count <= 0:
		return

	var fallback_bus := _get_safe_bus_name()
	if fallback_bus.is_empty() or not _is_bus_valid(fallback_bus):
		return

	_refresh_audio_buses_silent()

	var root := get_tree().root
	if not is_instance_valid(root):
		return

	_sanitize_node_recursive(root)


func _sanitize_node_recursive(node: Node) -> void:
	if not is_instance_valid(node):
		return

	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		_sanitize_single_audio_node(node)

	for child in node.get_children():
		_sanitize_node_recursive(child)


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return

	var is_gesture = (
		(event is InputEventMouseButton and event.pressed)
		or (event is InputEventKey and event.pressed)
		or (event is InputEventScreenTouch and event.pressed)
	)
	if is_gesture:
		_audio_unlocked = true
		_sanitize_audio_system_silent()


func _refresh_audio_buses_silent() -> void:
	if OS.has_feature("web"):
		if MUSIC_ENABLED:
			_apply_safe_bus_silent(music_player, "Master")
		_apply_safe_bus_silent(sfx_player, "Master")
		return

	if MUSIC_ENABLED:
		_apply_safe_bus_silent(music_player, "Music")
	_apply_safe_bus_silent(sfx_player, "SFX")


func _apply_safe_bus_silent(player: AudioStreamPlayer, preferred_bus: String) -> void:
	if not is_instance_valid(player):
		return
	var safe_bus := _get_safe_bus_name(preferred_bus)
	if safe_bus.is_empty() or not _is_bus_valid(safe_bus):
		if player.playing:
			player.stop()
		return
	if String(player.bus) != safe_bus:
		player.bus = safe_bus


func _ensure_web_safe_player(player: AudioStreamPlayer) -> bool:
	if not is_inside_tree() or not is_instance_valid(player) or AudioServer.bus_count <= 0:
		return false
	if OS.has_feature("web") and not _audio_unlocked:
		return false

	var preferred := "Master" if OS.has_feature("web") else String(player.bus)
	var safe_bus := _get_safe_bus_name(preferred)
	if safe_bus.is_empty() or not _is_bus_valid(safe_bus):
		return false

	if String(player.bus) != safe_bus:
		player.bus = safe_bus

	return _is_bus_valid(String(player.bus))


func _linear_to_safe_db(linear_value: float) -> float:
	if not is_finite(linear_value) or linear_value <= 0.0001:
		return -80.0
	return linear_to_db(clampf(linear_value, 0.0001, 1.0))


func _kill_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null


# =========================
# MUSIC (DISABLED)
# =========================

func play_music(_stream: AudioStream, _fade_duration := 0.5) -> void:
	return
	_pending_music_stream = null
	_kill_music_tween()
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stop()


func stop_music(_fade_duration := 0.5) -> void:
	return
	_pending_music_stream = null
	_kill_music_tween()
	if is_instance_valid(music_player) and music_player.playing:
		music_player.stop()


func set_music_volume(value: float) -> void:
	if not is_finite(value):
		return
	music_volume = clampf(value, 0.0, 1.0)


# =========================
# SFX
# =========================

func play_sfx(stream: AudioStream, volume := 1.0) -> void:
	if stream == null or not _ensure_web_safe_player(sfx_player):
		return

	var safe_vol := clampf(volume, 0.0, 1.0) if is_finite(volume) else 0.0
	var combined_vol := clampf(sfx_volume * safe_vol, 0.0, 1.0)
	sfx_player.stream = stream
	sfx_player.volume_db = _linear_to_safe_db(combined_vol)
	sfx_player.play()


func set_sfx_volume(value: float) -> void:
	if not is_finite(value):
		return
	sfx_volume = clampf(value, 0.0, 1.0)
