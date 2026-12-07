extends Node2D

@onready var mc = $MC
@onready var boss = $Boss1
@onready var player_hp_bar: ProgressBar = $"PlayerHUD/Control/MarginContainer/HBoxContainer/VBoxContainer/Health HP"
@onready var player_energy_bar: ProgressBar = $"PlayerHUD/Control/MarginContainer/HBoxContainer/VBoxContainer/Energy bar"
@onready var boss_hp_bar: ProgressBar = $StageHUD/Layout/BossHP
@onready var result_label: Label = $StageHUD/Layout/Result

func _ready() -> void:
	await Global.mc_loaded
	Global.play_music(preload("res://assets/audios/stage1.mp3"))
	#player_hp_bar.max_value = mc.health
	#player_hp_bar.value = mc.health
	#player_energy_bar.max_value = mc.MAX_ENERGY
	#player_energy_bar.value = mc.energy
	#player_energy_bar.tooltip_text = "Energi MC"
	#boss_hp_bar.max_value = boss.health
	#boss_hp_bar.value = boss.health

func _physics_process(_delta: float) -> void:
	if (mc==null):
		return
	#player_hp_bar.value = mc.health
	#player_energy_bar.value = mc.energy
	#boss_hp_bar.value = boss.health
	#if not result_label.visible and (mc.health <= 0 or boss.health <= 0):
		#result_label.text = "MITRO KALAH" if boss.health <= 0 else "PEMAIN KALAH"
		#result_label.show()
		#mc.can_move = false
		#mc.can_take_damage = false
		#boss.process_mode = Node.PROCESS_MODE_DISABLED

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
