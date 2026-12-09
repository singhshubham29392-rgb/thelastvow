extends Node
## Automated controller traversal. Uses real movement/collision, never teleporting.
var chapter: Node3D
var player: FirstPersonPlayer
var targets: Array[Dictionary] = []
var target_index := 0
var running := false
var stalled := 0.0
var previous_position := Vector3.ZERO
var mode := "normal"
var scripted_gate_open_wait := 0.0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="):
			mode = arg.trim_prefix("--route=")
	GameManager.start_new_game()
	SettingsManager.apply_settings({"horror_intensity": "high"})
	chapter = load("res://scenes/chapters/chapter_01/chapter_01.tscn").instantiate()
	add_child(chapter)
	player = chapter.get_node("Player")
	while chapter.get("journey") == null or not player.is_physics_processing():
		await get_tree().process_frame
	player.health = 100.0
	targets.append({"point": chapter.get_node("Pickups/FlashlightByWreck").global_position, "node": chapter.get_node("Pickups/FlashlightByWreck")})
	targets.append({"point": chapter.get_node("Pickups/MedicalKitBesideWreck").global_position, "node": chapter.get_node("Pickups/MedicalKitBesideWreck")})
	var z := 94.0
	var route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
	var key_added := false
	while z > route.END_Z + 2.0:
		var x: float = route.trail_x(z, Callable(chapter, "_road_center_x")) if z < route.JOIN_Z else chapter.call("_road_center_x", z)
		targets.append({"point": Vector3(x, chapter.call("_terrain_height", x, z), z)})
		for clue in chapter.expanded_forest.clues:
			if z <= clue.global_position.z and z + 2.0 > clue.global_position.z:
				# The cabin is a real side excursion. Follow its authored connector
				# through the doorway instead of steering laterally through a wall.
				if clue.flag == "expanded_cabin_map":
					_append_cabin_visit(clue)
				else:
					targets.append({"point": clue.global_position, "node": clue})
		if z <= chapter._key_position.z and not key_added:
			key_added = true
			var key := chapter.get_node("Pickups/CastleKeyOnMossyRock")
			targets.append({"point": key.global_position, "node": key})
		if mode == "exploration" and int(-z) in [200, 350, 600, 900]:
			targets.append({"point": Vector3(x + 9.0, 0, z + 20.0)})
			targets.append({"point": Vector3(x, 0, z)})
		z -= 2.0
	var gate := chapter.get_node("CastleEntrance/BlackwoodCastleEntrance")
	targets.append({"point": gate.global_position + Vector3(0, 0, 3), "node": gate})
	targets.append({"point": gate.global_position + Vector3(0, 0, -4)})
	gate.chapter_exit_triggered.connect(func():
		Input.action_release("move_forward")
		print("AUTOMATED_ROUTE_RESULT mode=%s %s" % [mode, JSON.stringify(chapter.journey.report())])
		get_tree().quit())
	previous_position = player.global_position
	running = true

func _append_cabin_visit(clue: Area3D) -> void:
	var route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
	var cabin := chapter.get_node("ExpandedForest/AbandonedSurveyCabin") as Node3D
	var cabin_x := cabin.global_position.x
	var door_z := cabin.global_position.z + 4.0
	var approach_z := door_z + 3.0
	var start_z := -205.0
	var connector: Array[Vector3] = []
	for index in range(0, 25):
		var t := float(index) / 24.0
		var z := lerpf(start_z, approach_z, t)
		var x := route.trail_x(z, Callable(chapter, "_road_center_x")) + lerpf(-2.0, cabin_x - route.trail_x(approach_z, Callable(chapter, "_road_center_x")), t)
		connector.append(Vector3(x, chapter.call("_terrain_height", x, z), z))
	targets.append({"point": connector[0], "tolerance": 5.0})
	for index in range(1, connector.size()):
		targets.append({"point": connector[index], "tolerance": 5.0})
	# Center the capsule three metres outside the real doorway, then pass straight
	# through its 2.4 m opening; aligning at the wall plane clips the frame.
	targets.append({"point": Vector3(cabin_x, chapter.call("_terrain_height", cabin_x, approach_z), approach_z), "tolerance": 0.6})
	targets.append({"point": Vector3(cabin_x, chapter.call("_terrain_height", cabin_x, door_z), door_z), "tolerance": 0.6})
	var inside_z := door_z - 2.0
	targets.append({"point": Vector3(cabin_x, chapter.call("_terrain_height", cabin_x, inside_z), inside_z), "tolerance": 3.0})
	targets.append({"point": clue.global_position, "node": clue})
	for index in range(connector.size() - 1, -1, -1):
		targets.append({"point": connector[index], "tolerance": 5.0})

func _physics_process(delta: float) -> void:
	if not running or not is_instance_valid(player):
		return
	if scripted_gate_open_wait > 0.0:
		Input.action_release("move_forward")
		scripted_gate_open_wait = maxf(0.0, scripted_gate_open_wait - delta)
		return
	if player.is_dead:
		_finish_failure("player died")
		return
	if target_index >= targets.size():
		_finish_failure("route exhausted without transition")
		return
	var target: Dictionary = targets[target_index]
	var point: Vector3 = target.point
	var direction := point - player.global_position
	direction.y = 0
	var threshold := 2.0 if target.has("node") else float(target.get("tolerance", 0.7))
	if direction.length() < threshold:
		if target.has("node") and is_instance_valid(target.node):
			target.node.interact(player)
			if target.node is CastleEntranceGate and target.node.is_open:
				scripted_gate_open_wait = target.node.opening_duration + 0.1
		target_index += 1
		return
	player.rotation.y = atan2(-direction.x, -direction.z)
	Input.action_press("move_forward")
	if player.health < 60.0 and GameManager.has_item("medical_kit"):
		player.use_medical_kit()
	if player.global_position.distance_to(previous_position) < 0.01:
		stalled += delta
	else:
		stalled = 0.0
	previous_position = player.global_position
	if stalled > 8.0:
		_finish_failure("collision stall at waypoint %d target=%s target_node=%s position=%s" % [target_index, targets[target_index].get("point"), targets[target_index].get("node", null), player.global_position])

func _finish_failure(reason: String) -> void:
	Input.action_release("move_forward")
	print("AUTOMATED_ROUTE_INCOMPLETE mode=%s reason=%s %s" % [mode, reason, JSON.stringify(chapter.journey.report())])
	get_tree().quit(1)
