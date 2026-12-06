extends RefCounted

const LEARNING_RATE := 0.25
const DISCOUNT := 0.8
const EXPLORATION := 0.2

var table: Dictionary = {}

func _values(state: String) -> PackedFloat32Array:
	if not table.has(state):
		table[state] = PackedFloat32Array([0, 0, 0, 0])
	return table[state]

func choose(state: String, action_count: int) -> int:
	if randf() < EXPLORATION:
		return randi_range(0, action_count - 1)

	var values := _values(state)
	var best: Array[int] = [0]
	for action in range(1, action_count):
		if values[action] > values[best[0]]:
			best = [action]
		elif values[action] == values[best[0]]:
			best.append(action)
	return best.pick_random()

func learn(state: String, action: int, reward: float, next_state: String, next_action_count: int) -> void:
	var future := 0.0
	if next_action_count > 0:
		var next_values := _values(next_state)
		future = next_values[0]
		for index in range(1, next_action_count):
			future = maxf(future, next_values[index])

	var values := _values(state)
	values[action] += LEARNING_RATE * (reward + DISCOUNT * future - values[action])
	table[state] = values
