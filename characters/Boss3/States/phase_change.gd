extends State
## Mitro berubah wujud menjadi Slime Krakatau. Boss kebal selama transformasi.

@export var duration := 1.8
@onready var boss = $"../.."
var t := 0.0
var swapped := false

func enter() -> void:
	boss.stop_moving()
	boss.can_be_hurt = false
	boss.current_move_label = "Berubah wujud!"
	t = 0.0
	swapped = false

func physics_update(delta: float) -> void:
	t += delta
	var glow := absf(sin(t * 12.0))
	boss.sprite.position = Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0))
	boss.sprite.modulate = Color(1.0 + glow * 0.6, 1.0 - glow * 0.3, 1.0 - glow * 0.6)
	if not swapped and t >= duration * 0.5:
		swapped = true
		boss.become_krakatau()
	if t >= duration:
		transition("Wander")

func exit() -> void:
	boss.sprite.position = Vector2.ZERO
	boss.sprite.modulate = boss.base_modulate
	boss.can_be_hurt = boss.health > 0
