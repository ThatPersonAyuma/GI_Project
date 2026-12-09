extends Node

signal boss_health_change
signal CHASING(idx: int)
signal mc_health_change(current_amount: float)
signal mc_energy_change(current_amount: float)
signal mc_loaded
signal boss_stage_configured(stage_id, mods)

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

	var error := _safe_change_scene(filename)
	if error != OK:
		stage_modifiers = previous_modifiers
		push_error("Gagal membuka stage %d (%d)" % [stage_id, error])


func play_cutscene(cutscene_id: String) -> void:
	if not cutscene_routes.has(cutscene_id):
		push_warning("Cutscene tidak ditemukan: " + cutscene_id)
		return

	active_cutscene = cutscene_id
	var timeline_path := "res://dialogic/timelines/%s.dtl" % cutscene_id
	if Dialogic:
		Dialogic.start(timeline_path)


func _on_timeline_ended() -> void:
	running_scene = false
	print("Current scene: ", current_scene)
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
	if not is_inside_tree():
		return ERR_UNCONFIGURED
	if not ResourceLoader.exists(path):
		push_error("Scene tidak ditemukan: " + path)
		return ERR_FILE_NOT_FOUND
	return get_tree().change_scene_to_file(path)


func _on_scene_changed() -> void:
	_load_bus_layout_if_exists()
	_refresh_audio_buses()
	_sanitize_tree_audio_buses()


func _sanitize_tree_audio_buses() -> void:
	if not is_inside_tree() or AudioServer.bus_count <= 0:
		return

	var fallback_bus := _get_fallback_bus_name()
	if fallback_bus.is_empty():
		return

	var root := get_tree().root
	if not is_instance_valid(root):
		return

	_sanitize_node_recursive(root, fallback_bus)


func _sanitize_node_recursive(node: Node, fallback_bus: String) -> void:
	if not is_instance_valid(node):
		return

	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		var current_bus: String = node.bus
		if OS.has_feature("web"):
			if current_bus != fallback_bus:
				node.bus = fallback_bus
		else:
			if AudioServer.get_bus_index(current_bus) == -1:
				node.bus = fallback_bus

	for child in node.get_children():
		_sanitize_node_recursive(child, fallback_bus)


func pause() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.open()


func unpause() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.close()


# =========================
# AUDIO (WEB-SAFE)
# =========================

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var music_volume := 0.8
var sfx_volume := 1.0
var _audio_unlocked := false


func _ready() -> void:
	boss_stage_configured.connect(configure_stage)

	if get_tree() and not get_tree().scene_changed.is_connected(_on_scene_changed):
		get_tree().scene_changed.connect(_on_scene_changed)

	pause_menu = PAUSE_MENU.instantiate()
	get_tree().root.add_child.call_deferred(pause_menu)
	pause_menu.hide()

	_load_bus_layout_if_exists()

	music_player = AudioStreamPlayer.new()
	sfx_player = AudioStreamPlayer.new()
	add_child(music_player)
	add_child(sfx_player)

	_refresh_audio_buses()
	_sanitize_tree_audio_buses()

	if Dialogic and not Dialogic.timeline_ended.is_connected(_on_timeline_ended):
		Dialogic.timeline_ended.connect(_on_timeline_ended)


func _load_bus_layout_if_exists() -> void:
	if not ResourceLoader.exists(BUS_LAYOUT_PATH):
		return

	var layout := ResourceLoader.load(BUS_LAYOUT_PATH)
	if layout is AudioBusLayout:
		AudioServer.set_bus_layout(layout)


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
		_refresh_audio_buses()
		_sanitize_tree_audio_buses()


func _get_fallback_bus_name() -> String:
	if AudioServer.bus_count <= 0:
		return ""
	if AudioServer.get_bus_index("Master") != -1:
		return "Master"
	return AudioServer.get_bus_name(0)


func _refresh_audio_buses() -> void:
	if OS.has_feature("web"):
		_apply_master_bus(music_player)
		_apply_master_bus(sfx_player)
		return

	_apply_bus_safely(music_player, "Music")
	_apply_bus_safely(sfx_player, "SFX")


func _apply_master_bus(player: AudioStreamPlayer) -> void:
	var fallback := _get_fallback_bus_name()
	if not is_instance_valid(player) or fallback.is_empty():
		return
	player.bus = fallback


func _apply_bus_safely(player: AudioStreamPlayer, bus_name: String) -> void:
	var fallback := _get_fallback_bus_name()
	if not is_instance_valid(player) or fallback.is_empty():
		return

	if AudioServer.get_bus_index(bus_name) != -1:
		player.bus = bus_name
	else:
		player.bus = fallback
		push_warning("Audio bus '%s' tidak ditemukan, menggunakan '%s'." % [bus_name, fallback])


func _can_play_audio(player: AudioStreamPlayer) -> bool:
	if not is_inside_tree() or not is_instance_valid(player) or AudioServer.bus_count <= 0:
		return false
	if AudioServer.get_bus_index(player.bus) == -1:
		if OS.has_feature("web"):
			_apply_master_bus(player)
		else:
			_apply_bus_safely(player, player.bus)
	if AudioServer.get_bus_index(player.bus) == -1:
		return false
	if OS.has_feature("web") and not _audio_unlocked:
		return false
	return true


func _linear_to_safe_db(linear_value: float) -> float:
	var clamped := clampf(linear_value, 0.0001, 1.0)
	return linear_to_db(clamped) if linear_value > 0.0001 else -80.0


# =========================
# MUSIC
# =========================

func play_music(stream: AudioStream, fade_duration := 0.5) -> void:
	if stream == null or not is_inside_tree() or not is_instance_valid(music_player):
		return
	if music_player.stream == stream and music_player.playing:
		return
	if not _can_play_audio(music_player):
		return

	if music_player.playing and fade_duration > 0.0:
		var fade_out := create_tween()
		fade_out.tween_property(music_player, "volume_db", -40.0, fade_duration)
		await fade_out.finished
		if not is_inside_tree() or not is_instance_valid(music_player):
			return

	music_player.stream = stream
	var target_db := _linear_to_safe_db(music_volume)

	if fade_duration > 0.0:
		music_player.volume_db = -40.0
		music_player.play()
		var fade_in := create_tween()
		fade_in.tween_property(music_player, "volume_db", target_db, fade_duration)
	else:
		music_player.volume_db = target_db
		music_player.play()


func stop_music(fade_duration := 0.5) -> void:
	if not is_inside_tree() or not is_instance_valid(music_player) or not music_player.playing:
		return

	if fade_duration > 0.0:
		var tween := create_tween()
		tween.tween_property(music_player, "volume_db", -40.0, fade_duration)
		await tween.finished
		if not is_inside_tree() or not is_instance_valid(music_player):
			return

	music_player.stop()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if is_inside_tree() and is_instance_valid(music_player):
		music_player.volume_db = _linear_to_safe_db(music_volume)


# =========================
# SFX
# =========================

func play_sfx(stream: AudioStream, volume := 1.0) -> void:
	if stream == null or not _can_play_audio(sfx_player):
		return

	var combined_vol := clampf(sfx_volume * clampf(volume, 0.0, 1.0), 0.0, 1.0)
	sfx_player.stream = stream
	sfx_player.volume_db = _linear_to_safe_db(combined_vol)
	sfx_player.play()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
