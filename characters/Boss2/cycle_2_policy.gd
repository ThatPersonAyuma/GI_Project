extends RefCounted

const LEARNING_RATE := 0.25
const DISCOUNT := 0.8
const EXPLORATION := 0.2

var table: Dictionary = {}
var total_actions: int

func _init(action_count: int) -> void:
	total_actions = action_count

func _values(state: String) -> PackedFloat32Array:
	if not table.has(state):
		var values := PackedFloat32Array()
		values.resize(total_actions)
		table[state] = values
	return table[state]

func get_q_value(state: String, action: int) -> float:
	if not table.has(state):
		return 0.0
	return table[state][action]

func choose(state: String, action_count: int, first_action: int = 0) -> int:
	if randf() < EXPLORATION:
		return randi_range(first_action, action_count - 1)

	var values := _values(state)
	var best: Array[int] = [first_action]
	for action in range(first_action + 1, action_count):
		if values[action] > values[best[0]]:
			best = [action]
		elif values[action] == values[best[0]]:
			best.append(action)
	return best.pick_random()

func learn(state: String, action: int, reward: float, next_state: String, next_action_count: int, next_first_action: int = 0) -> void:
	var future := 0.0
	if next_first_action < next_action_count:
		var next_values := _values(next_state)
		future = next_values[next_first_action]
		for index in range(next_first_action + 1, next_action_count):
			future = maxf(future, next_values[index])

	var values := _values(state)
	values[action] += LEARNING_RATE * (reward + DISCOUNT * future - values[action])
	table[state] = values
