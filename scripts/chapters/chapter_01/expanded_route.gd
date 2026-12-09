extends RefCounted
## Shared geometry contract for the extension. The original 250 m forest is retained.
const JOIN_Z := -125.0
const END_Z := -1620.0
const CHUNK_LENGTH := 100.0
const AREAS := [
	{"id": "accident", "title": "The Accident", "z": 99.0},
	{"id": "whispers", "title": "The Whispering Woods", "z": 35.0},
	{"id": "cabin", "title": "The Abandoned Cabin", "z": -220.0},
	{"id": "quarantine", "title": "The Quarantine Zone", "z": -430.0},
	{"id": "crossroads", "title": "Four Paths", "z": -780.0},
	{"id": "key", "title": "The Lost Key Search", "z": -1070.0},
	{"id": "deep", "title": "The Deep Forest", "z": -1280.0},
	{"id": "run", "title": "Final Castle Approach", "z": -1530.0},
]

static func road_x(z: float) -> float:
	var travel := maxf(0.0, JOIN_Z - z)
	var entrance_blend := smoothstep(0.0, 45.0, travel)
	var exit_blend := smoothstep(END_Z, END_Z + 45.0, z)
	# The extension meanders enough to build a forest route, while keeping the
	# complete required journey inside the requested 1.5–2.5 km travel band.
	return (25.0 * sin(travel * 0.033) + 6.0 * sin(travel * 0.09)) * entrance_blend * exit_blend

static func trail_x(z: float, road: Callable) -> float:
	# A marked drainage-cut detour passes the quarantine roadblock and rejoins
	# the road after the checkpoint. This adds navigable space without delaying
	# the player or making the blocked road itself traversable.
	var leave := 1.0 - smoothstep(-450.0, -420.0, z)
	var return_to_road := smoothstep(-540.0, -510.0, z)
	var detour := minf(leave, return_to_road)
	return float(road.call(z)) + 26.0 * detour

static func area_at(z: float) -> int:
	var result := 0
	for index in AREAS.size():
		if z <= float(AREAS[index].z):
			result = index
	return result

static func sample_route(road: Callable, terrain: Callable, step := 1.0) -> PackedVector3Array:
	var points := PackedVector3Array()
	var z := 99.0
	while z > END_Z:
		var x: float = road.call(z)
		points.append(Vector3(x, terrain.call(x, z), z))
		z -= step
	points.append(Vector3(road.call(END_Z), terrain.call(road.call(END_Z), END_Z), END_Z))
	return points

static func length_of(points: PackedVector3Array) -> float:
	var result := 0.0
	for index in range(1, points.size()):
		result += points[index - 1].distance_to(points[index])
	return result
