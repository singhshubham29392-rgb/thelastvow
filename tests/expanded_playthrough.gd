extends Node
## Automated controller traversal. Uses real movement/collision, never teleporting.
var chapter: Node3D
var player: FirstPersonPlayer
var targets: Array[Dictionary] = []
var target_index := 0
var running := false
var mode := "normal"
var scripted_gate_open_wait := 0.0
var simulation_time_scale := 1.0
var target_no_progress := 0.0
var best_target_distance := INF
var progress_target_index := -1
var next_progress_log := 60.0
var exploration_loops_queued := {}
var evasion_timer := 0.0
var evasion_action := ""

func _ready() -> void:
	# A lethal test hit opens the player's pause/death overlay. Keep the harness
	# alive so it can report the failed route instead of silently hanging paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="):
			mode = arg.trim_prefix("--route=")
		elif arg.begins_with("--time-scale="):
			simulation_time_scale = clampf(float(arg.trim_prefix("--time-scale=")), 1.0, 4.0)
	Engine.time_scale = simulation_time_scale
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
	var exploration_loop_ranges: Array[Vector2] = []
	while z > route.END_Z + 2.0:
		var inside_exploration_loop := false
		if mode == "exploration":
			for span in exploration_loop_ranges:
				if z <= span.x and z >= span.y:
					inside_exploration_loop = true
					break
			if not inside_exploration_loop:
				for loop_anchor in chapter.expanded_forest.optional_anchors:
					var loop_id := str(loop_anchor.id)
					var loop_index := int(loop_id.get_slice("_", 2))
					var loop_top: float = float(route.JOIN_Z) - float(loop_index) * float(route.CHUNK_LENGTH)
					var loop_start: float = loop_top - 12.0
					var loop_end: float = loop_top - 88.0
					if not exploration_loops_queued.has(loop_id) and z <= loop_start + 0.5 and z > loop_start - 1.5:
						_append_optional_loop(loop_id)
						exploration_loops_queued[loop_id] = true
						exploration_loop_ranges.append(Vector2(loop_start, loop_end))
						inside_exploration_loop = true
						break
		if not inside_exploration_loop:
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
		z -= 2.0
	var gate := chapter.get_node("CastleEntrance/BlackwoodCastleEntrance")
	targets.append({"point": gate.global_position + Vector3(0, 0, 3), "node": gate})
	targets.append({"point": gate.global_position + Vector3(0, 0, -4)})
	gate.chapter_exit_triggered.connect(func():
		Input.action_release("move_forward")
		print("AUTOMATED_ROUTE_RESULT mode=%s %s" % [mode, JSON.stringify(chapter.journey.report())])
		get_tree().quit())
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

func _append_optional_loop(loop_id: String) -> void:
	# Route B follows the actual built muddy trail geometry rather than a guessed
	# off-road coordinate that can point into a tree or terrain bank.
	var route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
	var loop_index := int(loop_id.get_slice("_", 2))
	var top: float = float(route.JOIN_Z) - float(loop_index) * float(route.CHUNK_LENGTH)
	var side := -1.0 if loop_index % 2 == 0 else 1.0
	for sample in range(13):
		var t := float(sample) / 12.0
		var z: float = top - 12.0 - 76.0 * t
		var offset := side * (3.0 + 9.0 * sin(PI * t))
		var x := route.trail_x(z, Callable(chapter, "_road_center_x")) + offset
		targets.append({"point": Vector3(x, chapter.call("_terrain_height", x, z), z), "tolerance": 1.7})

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
	var threshold := 2.0 if target.has("node") else float(target.get("tolerance", 1.1))
	if target.has("node") and target.node.get_script() != null and target.node.get_script().resource_path == "res://scripts/interactables/forest_clue.gd":
		threshold = 3.5
	if direction.length() < threshold:
		target_no_progress = 0.0
		progress_target_index = -1
		if target.has("node") and is_instance_valid(target.node):
			target.node.interact(player)
			if target.node is CastleEntranceGate and target.node.is_open:
				scripted_gate_open_wait = target.node.opening_duration + 0.1
		target_index += 1
		return
	var distance_to_target := direction.length()
	if progress_target_index != target_index:
		progress_target_index = target_index
		best_target_distance = distance_to_target
		target_no_progress = 0.0
	elif distance_to_target < best_target_distance - 0.15:
		best_target_distance = distance_to_target
		target_no_progress = 0.0
	else:
		target_no_progress += delta
	if target_no_progress > 24.0:
		_finish_failure("no waypoint progress for 24 gameplay seconds at waypoint %d distance=%.2f best=%.2f target=%s position=%s" % [target_index, distance_to_target, best_target_distance, point, player.global_position])
		return
	evasion_timer = maxf(0.0, evasion_timer - delta)
	var nearby_chase := false
	for enemy in get_tree().get_nodes_in_group("chapter_01_active_enemy"):
		if not enemy is ForestStalker:
			continue
		var stalker := enemy as ForestStalker
		var to_enemy := stalker.global_position - player.global_position
		var enemy_distance := to_enemy.length()
		if stalker.ai_state == &"chase" and enemy_distance < 26.0:
			nearby_chase = true
		if mode == "survival" and evasion_timer <= 0.0 and stalker.visible and enemy_distance < 2.8 and direction.normalized().dot(to_enemy.normalized()) > 0.4:
			# Human survival input includes a lateral dodge when a real body blocks
			# the route line. Do not fake passage through monster collision.
			var enemy_on_right := player.global_basis.x.dot(to_enemy) > 0.0
			evasion_action = "move_left" if enemy_on_right else "move_right"
			evasion_timer = 0.75
			break
	if mode == "survival" and nearby_chase:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	player.rotation.y = atan2(-direction.x, -direction.z)
	if evasion_timer > 0.0 and not evasion_action.is_empty():
		Input.action_release("move_forward")
		Input.action_release("move_left" if evasion_action == "move_right" else "move_right")
		Input.action_press(evasion_action)
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")
		Input.action_press("move_forward")
	if player.health < 82.0 and GameManager.has_item("medical_kit"):
		player.use_medical_kit()
	var route_elapsed := float(chapter.journey.elapsed)
	if route_elapsed >= next_progress_log:
		print("AUTOMATED_ROUTE_PROGRESS mode=%s elapsed=%.1f target=%d/%d position=%s health=%.1f" % [mode, route_elapsed, target_index, targets.size(), player.global_position, player.health])
		next_progress_log += 60.0

func _finish_failure(reason: String) -> void:
	Input.action_release("move_forward")
	if get_tree().paused:
		get_tree().paused = false
	print("AUTOMATED_ROUTE_INCOMPLETE mode=%s reason=%s player_dead=%s health=%.1f %s" % [mode, reason, str(player.is_dead), player.health, JSON.stringify(chapter.journey.report())])
	get_tree().quit(1)
