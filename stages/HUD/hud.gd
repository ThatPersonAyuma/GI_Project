extends CanvasLayer

@onready var health_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Health HP"
@onready var energy_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Energy bar"
@onready var healt_boss = $"Health Boss"

@export var mc: CharacterBody2D
@export var boss: CharacterBody2D

static var death_screen := preload("res://stages/HUD/death_scene.tscn")

var is_dead := false


func _ready() -> void:
	Global.mc_energy_change.connect(on_energy_change)
	Global.mc_health_change.connect(on_health_change)
	Global.boss_health_change.connect(on_boss_health_change)

	health_bar.max_value = mc.MAX_HEALTH
	health_bar.value = mc.MAX_HEALTH

	energy_bar.max_value = mc.MAX_ENERGY
	energy_bar.value = mc.energy

	healt_boss.max_value = boss.MAX_HEALTH
	healt_boss.value = boss.MAX_HEALTH


func on_health_change(current_amount):
	health_bar.value = current_amount

	if current_amount <= 0:
		show_death_screen()


func on_energy_change(current_amount):
	energy_bar.value = current_amount


func on_boss_health_change(current_amount):
	healt_boss.value = current_amount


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
