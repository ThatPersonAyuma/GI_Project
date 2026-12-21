extends CanvasLayer

@onready var health_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Health HP"
@onready var energy_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Energy bar"
@onready var healt_boss = $"Health Boss"
@onready var boss_buff = $Buffs/BossBuff
@onready var mc_buff = $Buffs/Speed
@onready var slow_icon = $Buffs/Slow
@onready var burn_icon = $Buffs/Burn
@export var mc: CharacterBody2D
@export var boss: CharacterBody2D

static var death_screen := preload("res://stages/HUD/death_scene.tscn")

var is_dead := false


func _ready() -> void:
	await Global.mc_loaded
	Global.mc_energy_change.connect(on_energy_change)
	Global.mc_health_change.connect(on_health_change)
	Global.boss_health_change.connect(on_boss_health_change)

	health_bar.max_value = mc.MAX_HEALTH
	health_bar.value = mc.MAX_HEALTH

	energy_bar.max_value = mc.MAX_ENERGY
	energy_bar.value = mc.energy

	healt_boss.max_value = boss.MAX_HEALTH
	healt_boss.value = boss.MAX_HEALTH
	if (PrestageEvaluator.boss_debuf):
		boss_buff.visible = true
	if (PrestageEvaluator.mc_speed_buff):
		mc_buff.visible = true


func on_health_change(current_amount):
	health_bar.value = current_amount

	if current_amount <= 0:
		show_death_screen()


func on_energy_change(current_amount):
	energy_bar.value = current_amount


func on_boss_health_change(current_amount):
	healt_boss.value = current_amount

func _update():
	slow_icon.visible = Global.Player.slowed_val>0
	#burn_icon.visible = 

func show_death_screen() -> void:
	if is_dead:
		return

	is_dead = true

	# Hentikan gameplay
	get_tree().paused = true

	# Instantiate Death Screen
	var instance = death_screen.instantiate()
	instance.process_mode = Node.PROCESS_MODE_ALWAYS

	get_tree().root.add_child(instance)
