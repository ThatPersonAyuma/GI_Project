extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.play_music(preload("res://assets/audios/menu.mp3"))
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_start_pressed() -> void:
	pass # Replace with function body.


func _on_settings_pressed() -> void:
	pass # Replace with function body.


func _on_quit_pressed() -> void:
	get_tree().quit() 
