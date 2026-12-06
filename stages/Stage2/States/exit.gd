extends State

@onready var boss = $"../.."

func enter() -> void:
	boss.finish_presentation()
