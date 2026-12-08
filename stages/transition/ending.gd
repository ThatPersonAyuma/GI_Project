extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Dialogic.start("good ending")
	await Dialogic.timeline_ended
	Global.go_to("res://stages/MainMenu/mainmenu.tscn")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
