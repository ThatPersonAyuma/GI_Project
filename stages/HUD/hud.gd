extends CanvasLayer

@onready var health_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Health HP"
@onready var energy_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Energy bar"
@onready var mc=$"../.."
@onready var healt_boss:=$"Health Boss"
@export var boss: CharacterBody2D
# Called when the node enters the scene tree for the first time.

func _ready() -> void:
	Global.mc_energy_change.connect(on_energy_change)
	Global.mc_health_change.connect(on_health_change)
	Global.boss_health_change.connect(on_boss_health_change)
	await Global.mc_loaded
	health_bar.max_value = mc.MAX_HEALTH
	health_bar.value = mc.MAX_HEALTH
	energy_bar.max_value = mc.MAX_ENERGY
	energy_bar.value = mc.energy
	healt_boss.max_value = boss.MAX_HEALTH
	healt_boss.value = boss.health
	

func on_health_change(current_amount):
	health_bar.value = current_amount
	
func on_energy_change(current_amount):
	energy_bar.value = current_amount

func on_boss_health_change(current_amount):
	healt_boss.value = current_amount

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
