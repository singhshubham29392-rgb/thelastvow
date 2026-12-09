extends Node
## Measures the authored Chapter 1 trail geometry in the live level. These are
## continuous movement lower bounds, not observed player playthrough duration.
const Route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")

const WALK_SPEED := 4.4
const SPRINT_SPEED := 7.0
const START_Z := 99.0
const GATE_Z := Route.END_Z
const STEP := 0.2

func _ready() -> void:
	var chapter: Node3D = load("res://scenes/chapters/chapter_01/chapter_01.tscn").instantiate()
	add_child(chapter)
	while chapter.get("journey") == null:
		await get_tree().process_frame

	var length := 0.0
	var previous := Vector3.INF
	var samples := 0
	var z := START_Z
	while z >= GATE_Z:
		var x: float = float(chapter.call("_road_center_x", z))
		if z < Route.JOIN_Z:
			x = Route.trail_x(z, Callable(chapter, "_road_center_x"))
		var y: float = float(chapter.call("_terrain_height", x, z))
		var point := Vector3(x, y, z)
		if previous != Vector3.INF:
			length += previous.distance_to(point)
		previous = point
		samples += 1
		z -= STEP

	var walk_seconds := length / WALK_SPEED
	var sprint_seconds := length / SPRINT_SPEED
	print("MODULE1_ROUTE_GEOMETRY samples=%d length_m=%.1f continuous_walk_min=%.2f continuous_sprint_min=%.2f gate_z=%.1f" % [
		samples, length, walk_seconds / 60.0, sprint_seconds / 60.0, GATE_Z,
	])
	get_tree().quit(0)
