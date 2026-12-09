extends Node
## Measures the actual walkable road centreline in the live Chapter 1 scene and
## converts it into traversal time. This is a geometric lower bound on a normal
## playthrough (it excludes pickups, wrong turns, hiding and scripted events).

const WALK_SPEED := 4.4
const SPRINT_SPEED := 7.0
const START_Z := 99.0
const GATE_Z := -113.0
const STEP := 0.2

func _ready() -> void:
	var chapter: Node3D = load("res://scenes/chapters/chapter_01/chapter_01.tscn").instantiate()
	add_child(chapter)
	await get_tree().process_frame
	await get_tree().process_frame

	var length := 0.0
	var previous := Vector3.INF
	var samples := 0
	var z := START_Z
	while z >= GATE_Z:
		var x: float = float(chapter.call("_road_center_x", z))
		var y: float = float(chapter.call("_terrain_height", x, z))
		var point := Vector3(x, y, z)
		if previous != Vector3.INF:
			length += previous.distance_to(point)
		previous = point
		samples += 1
		z -= STEP

	var walk_seconds := length / WALK_SPEED
	var sprint_seconds := length / SPRINT_SPEED
	# 48 authored horror beats at a conservative 2.5 s average player pause.
	var events_seconds := 48.0 * 2.5
	print("MODULE1_ROUTE_METRICS samples=%d length_m=%.1f walk_min=%.2f sprint_min=%.2f walk_plus_48_events_min=%.2f" % [
		samples, length, walk_seconds / 60.0, sprint_seconds / 60.0, (walk_seconds + events_seconds) / 60.0,
	])
	get_tree().quit(0)
