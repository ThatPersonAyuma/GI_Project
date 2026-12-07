
extends Node

func triangle(x: float, a: float, b: float, c: float) -> float:
	if x <= a or x >= c:
		return 0.0
	elif x == b:
		return 1.0
	elif x < b:
		return (x - a) / (b - a)
	else:
		return (c - x) / (c - b)


func trapezoid(x: float, a: float, b: float,
			   c: float, d: float) -> float:

	if x < a or x > d:
		return 0.0
	elif x >= b and x <= c:
		return 1.0
	elif x < b:
		return (x - a) / (b - a)
	else:
		return (d - x) / (d - c)


func get_warning(distance: float) -> String:

	var hot = trapezoid(distance, 0, 0, 30, 70)
	var warm = triangle(distance, 30, 100, 170)
	var cool = triangle(distance, 100, 200, 300)
	var very_cool = trapezoid(distance, 200, 300, 500, 500)

	var result = "VERY COOL"
	var highest = very_cool

	if cool > highest:
		highest = cool
		result = "COOL"

	if warm > highest:
		highest = warm
		result = "WARM"

	if hot > highest:
		highest = hot
		result = "HOT"

	return result
