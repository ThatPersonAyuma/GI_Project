extends Node2D

@onready var mc = $MC
@onready var boss = $Boss2
#@onready var player_hp_bar: ProgressBar = $"PlayerHUD/Control/MarginContainer/HBoxContainer/VBoxContainer/Health HP"
#@onready var player_energy_bar: ProgressBar = $"PlayerHUD/Control/MarginContainer/HBoxContainer/VBoxContainer/Energy bar"
#@onready var boss_hp_bar: ProgressBar = $StageHUD/Layout/BossStatus/BossHP
#@onready var attack_label: Label = $StageHUD/Layout/BossStatus/Attack
#@onready var round_label: Label = $StageHUD/Layout/BossStatus/Status
#@onready var result_label: Label = $StageHUD/Layout/Result

func _ready() -> void:
	Global.running_scene = true
	print("Setup running")
	Dialogic.start("Stage 2")
	Global.play_music(preload("res://assets/audios/stage2.mp3"))
	await Dialogic.timeline_ended
	await Global.mc_loaded
	#player_energy_bar.max_value = mc.MAX_ENERGY
	#player_energy_bar.value = mc.energy
	#player_energy_bar.tooltip_text = "Energi MC"
	#player_hp_bar.max_value = mc.health
	#player_hp_bar.value = mc.health
	#boss_hp_bar.max_value = boss.boss_hp
	#boss_hp_bar.value = boss.boss_hp
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and Dialogic.current_timeline != null:
		return

	if event.is_action_pressed("pause"):
		Global.pause()
		
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()

func _physics_process(_delta: float) -> void:
	var health := maxi(0, int(mc.health))
	var finished: bool = health <= 0 or boss.boss_hp <= 0
	if finished:
		mc.can_move = false
		#result_label.text = "MITRO KALAH" if boss.boss_hp <= 0 else "PEMAIN KALAH"
	#result_label.visible = finished
	var attack_name: String = boss.ACTION_NAMES[boss.action] if boss.action >= 0 else "Bersiap"
	if boss.fsm.current_state.name == &"Recovery":
		attack_name = "Celah serang"
	elif boss.fsm.current_state.name == &"Dash":
		attack_name = "Mitro dash"
	#player_hp_bar.value = health
	#player_energy_bar.value = mc.energy
	#boss_hp_bar.value = boss.boss_hp
	#attack_label.text = attack_name
	#round_label.text = "Bersih %d/%d  |  Update %d" % [boss.recent_rounds.count(true), boss.PERFORMANCE_WINDOW, boss.updates]
