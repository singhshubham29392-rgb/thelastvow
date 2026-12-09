extends RefCounted
class_name ForestRouteMonitor
## Samples route context at low frequency; no per-frame scene traversal.

var last_position := Vector3.ZERO
var previous_position := Vector3.ZERO
var has_sample := false
var offroad_seconds := 0.0
var backtrack_seconds := 0.0
var away_seconds := 0.0
var progress_direction := -1.0
var previous_objective_distance := -1.0
var _edge_visit_active := false
var _edge_closest_distance := INF
var _edge_closest_position := Vector3.ZERO

func sample(position: Vector3, road_x: Callable, delta: float, objective_position: Vector3 = Vector3.ZERO) -> Dictionary:
	if not has_sample:
		last_position = position
		previous_position = position
		has_sample = true
		previous_objective_distance = position.distance_to(objective_position) if objective_position != Vector3.ZERO else -1.0
		return {"offroad": false, "backtracking": false, "moving": false, "moving_away": false, "dead_end_return": false}
	var lateral := absf(position.x - float(road_x.call(position.z)))
	var offroad := lateral > 8.5
	var dz := position.z - last_position.z
	var moving := position.distance_to(last_position) > 0.5
	var backtracking := moving and dz * progress_direction < -0.5
	var objective_distance := position.distance_to(objective_position) if objective_position != Vector3.ZERO else -1.0
	var moving_away := moving and previous_objective_distance >= 0.0 and objective_distance > previous_objective_distance + 0.45
	if objective_distance >= 0.0:
		previous_objective_distance = objective_distance
	offroad_seconds = offroad_seconds + delta if offroad else maxf(0.0, offroad_seconds - delta * 0.5)
	backtrack_seconds = backtrack_seconds + delta if backtracking else maxf(0.0, backtrack_seconds - delta * 0.5)
	away_seconds = away_seconds + delta if moving_away else maxf(0.0, away_seconds - delta * 0.5)
	var boundary_distance := 125.0 - maxf(absf(position.x), absf(position.z))
	var dead_end_return := false
	if boundary_distance < 22.0:
		if not _edge_visit_active:
			_edge_visit_active = true
			_edge_closest_distance = boundary_distance
			_edge_closest_position = position
		elif boundary_distance < _edge_closest_distance:
			_edge_closest_distance = boundary_distance
			_edge_closest_position = position
	elif _edge_visit_active and boundary_distance > 28.0 and position.distance_to(_edge_closest_position) > 6.0:
		dead_end_return = true
		_edge_visit_active = false
		_edge_closest_distance = INF
	previous_position = last_position
	last_position = position
	return {"offroad": offroad_seconds >= 5.0, "moving_away": away_seconds >= 5.0, "backtracking": backtrack_seconds >= 4.0, "dead_end_return": dead_end_return, "moving": moving, "lateral_distance": lateral}
