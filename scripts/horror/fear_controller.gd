extends RefCounted
class_name ForestFearController
## Small adaptive state model. It changes event weighting without affecting gameplay.

var intensity := 0.0

func update(delta: float, offroad: bool, backtracking: bool, moving: bool) -> void:
	var target := 0.07
	if offroad:
		target += 0.24
	if backtracking:
		target += 0.2
	if not moving:
		target += 0.045
	intensity = move_toward(intensity, clampf(target, 0.0, 1.0), delta * 0.045)

func add_fear(amount: float) -> void:
	intensity = clampf(intensity + amount, 0.0, 1.0)

func event_weight(category: String) -> float:
	var weight := 1.0 + intensity * 0.8
	if category in ["wrong_turn", "deep_forest", "dead_end", "hidden"]:
		weight += 0.45
	return weight
