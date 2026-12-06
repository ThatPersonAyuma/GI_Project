extends CanvasLayer

@onready var health_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Health HP"
@onready var energy_bar = $"Control/MarginContainer/HBoxContainer/VBoxContainer/Energy bar"
@onready var mc=$"../.."
# Called when the node enters the scene tree for the first time.

func _ready() -> void:
	Global.mc_energy_change.connect(on_energy_change)
	Global.mc_health_change.connect(on_health_change)
	await Global.mc_loaded
	health_bar.max_value = Global.Player.MAX_HEALTH
	health_bar.value = Global.Player.MAX_HEALTH

func on_health_change(current_amount):
	health_bar.value = current_amount
	
func on_energy_change(current_amount):
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
