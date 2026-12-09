extends Node2D

func _ready() -> void:
	#await $SuitMinigame.finished
	#$SuitMinigame.queue_free()
	Dialogic.start("stage3")
