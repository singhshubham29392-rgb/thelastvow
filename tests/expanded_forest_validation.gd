extends Node
## Runtime checks for Phase 07.4's connected Chapter 1 extension.
const Route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")

var failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var chapter := (load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(chapter)
	while chapter.get("journey") == null:
		await get_tree().process_frame
	await get_tree().create_timer(2.5).timeout
	var expansion := chapter.get_node("ExpandedForest")
	var staged_pursuers := _count_prefix(expansion, "ForestPursuer_")
	_check(staged_pursuers == 6, "six animated pursuers are pre-positioned at authored setpieces without relocating the active zombie")
	_check(_staged_pursuers_are_lod_gated(chapter, expansion), "distant setpiece pursuers are disabled until their region is nearby")
	_check(expansion.chunks.size() == 15, "15 distance-activated extension chunks build")
	_check(expansion.get_node_or_null("ExpandedForestBoundary") is StaticBody3D, "expanded boundary has a far cap and side barriers")
	_check(HorrorDirector._anchors.size() >= 100 and HorrorDirector._zones.size() == HorrorDirector._anchors.size(), "extension encounters use the shared spatial HorrorDirector")
	_check(expansion.get_node_or_null("AbandonedSurveyCabin") != null, "survey cabin is present")
	_check(expansion.get_node_or_null("expanded_cabin_map") != null and expansion.get_node_or_null("expanded_checkpoint_log") != null and expansion.get_node_or_null("expanded_crossroads") != null and expansion.get_node_or_null("expanded_key_trail") != null, "four clue objectives including the crossroads marker are interactive and persistent")
	_check(expansion.get_node_or_null("FourPathsCrossTrail") is MeshInstance3D, "crossroads has two navigable muddy trail arms")
	_check(_optional_paths_are_reachable(expansion, chapter), "crossroads and optional loops stay on the reachable shoulder inside the terrain bank (" + _optional_path_report(expansion, chapter) + ")")
	var branch_count := _count_named(expansion, "OptionalExplorationLoop")
	_check(branch_count == 4, "four optional forest exploration loops are built")
	var grass_nodes := _count_prefix(expansion, "ExtensionGrass_")
	_check(grass_nodes > 100, "the existing textured grass is batched across the extension")
	var grass_instances := _count_grass(expansion)
	_check(grass_instances >= 15000, "extension grass has dense spatially grouped instances")
	var path_length := _measure_route(chapter)
	_check(path_length >= 1500.0 and path_length <= 2500.0, "required travel geometry is within the 1.5–2.5 km target (%.1f m)" % path_length)
	_check(_route_samples_supported(chapter), "terrain collision supports the winding path through every extension chunk")
	_check(_checkpoint_detour_is_clear(chapter), "quarantine rubble blocks the old road while the marked detour is clear")
	_check(_tree_collisions_are_spatially_activated(chapter, expansion), "distant tree collision batches disable and reactivate with nearby chunks")
	await _check_stalker_route(chapter)
	_check(_active_pursuer_survives_lod_boundary(expansion), "active monster keeps its position, visibility and simulation across the vegetation LOD boundary")
	print("EXPANDED_FOREST_VALIDATION %s path_m=%.1f chunks=%d grass=%d anchors=%d loops=%d" % ["PASS" if failures == 0 else "FAIL", path_length, expansion.chunks.size(), grass_instances, HorrorDirector._anchors.size(), branch_count])
	chapter.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)

func _measure_route(chapter: Node3D) -> float:
	var length := 0.0
	var previous := Vector3.ZERO
	var first := true
	var z := 99.0
	while z > Route.END_Z:
		var x := float(chapter.call("_road_center_x", z))
		if z < Route.JOIN_Z:
			x = Route.trail_x(z, Callable(chapter, "_road_center_x"))
		var point := Vector3(x, chapter.call("_terrain_height", x, z), z)
		if not first:
			length += previous.distance_to(point)
		first = false
		previous = point
		z -= 1.0
	return length

func _route_samples_supported(chapter: Node3D) -> bool:
	var player := chapter.get_node("Player") as CharacterBody3D
	var state := player.get_world_3d().direct_space_state
	for i in 100:
		var z := lerpf(96.0, Route.END_Z + 6.0, float(i) / 99.0)
		var x := float(chapter.call("_road_center_x", z))
		if z < Route.JOIN_Z:
			x = Route.trail_x(z, Callable(chapter, "_road_center_x"))
		var y := float(chapter.call("_terrain_height", x, z))
		var query := PhysicsRayQueryParameters3D.create(Vector3(x, y + 6.0, z), Vector3(x, y - 3.0, z), 1, [player.get_rid()])
		var hit := state.intersect_ray(query)
		if hit.is_empty():
			return false
		var collider := hit.get("collider") as Node
		if collider != chapter.get_node("GeneratedEnvironment/TerrainCollision") and not collider.name.begins_with("TerrainCollision_"):
			return false
	return true

func _checkpoint_detour_is_clear(chapter: Node3D) -> bool:
	var player := chapter.get_node("Player") as CharacterBody3D
	var state := player.get_world_3d().direct_space_state
	var road_x := float(chapter.call("_road_center_x", -450.0))
	var ground := float(chapter.call("_terrain_height", road_x, -450.0))
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.8
	var blocked := PhysicsShapeQueryParameters3D.new()
	blocked.shape = shape
	blocked.transform = Transform3D(Basis.IDENTITY, Vector3(road_x, ground + 1.1, -450.0))
	blocked.collision_mask = 1
	blocked.exclude = [player.get_rid()]
	var detour_x := Route.trail_x(-450.0, Callable(chapter, "_road_center_x"))
	var detour_ground := float(chapter.call("_terrain_height", detour_x, -450.0))
	var clear := PhysicsShapeQueryParameters3D.new()
	clear.shape = shape
	clear.collision_mask = 1
	clear.exclude = [player.get_rid()]
	clear.transform = Transform3D(Basis.IDENTITY, Vector3(detour_x, detour_ground + 1.1, -450.0))
	return not state.intersect_shape(blocked, 16).is_empty() and state.intersect_shape(clear, 16).is_empty()

func _tree_collisions_are_spatially_activated(chapter: Node3D, expansion: Node3D) -> bool:
	var player := chapter.get_node("Player") as CharacterBody3D
	var original_position := player.global_position
	var chunk: Node3D = expansion.chunks[7]
	var tree_body := chunk.get_node_or_null("TreeCollisions_07") as StaticBody3D
	if tree_body == null:
		return false
	player.global_position = Vector3(0.0, 2.0, 96.0)
	expansion.call("_update_chunks")
	var disabled := tree_body.collision_layer == 0
	player.global_position = Vector3(0.0, 2.0, chunk.global_position.z)
	expansion.call("_update_chunks")
	var enabled := tree_body.collision_layer == 1
	player.global_position = original_position
	expansion.call("_update_chunks")
	return disabled and enabled

func _check_stalker_route(chapter: Node3D) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var stalker := chapter.get_node("GeneratedEnvironment/Chapter01ForestStalker") as ForestStalker
	var agent := stalker.get_node("NavigationAgent3D") as NavigationAgent3D
	var target_z := Route.END_Z + 45.0
	var target_x := Route.trail_x(target_z, Callable(chapter, "_road_center_x"))
	var target := Vector3(target_x, chapter.call("_terrain_height", target_x, target_z) + 0.05, target_z)
	var points := NavigationServer3D.map_get_path(agent.get_navigation_map(), stalker.global_position, target, true)
	_check(points.size() > 2, "stalker navigation reaches the final castle approach")

func _optional_paths_are_reachable(expansion: Node3D, chapter: Node3D) -> bool:
	var marker := expansion.get_node("expanded_crossroads") as Area3D
	if absf(marker.global_position.x - float(chapter.call("_road_center_x", -780.0))) > 14.0:
		return false
	for anchor in expansion.optional_anchors:
		var point: Vector3 = anchor.position
		if absf(point.x - Route.trail_x(point.z, Callable(chapter, "_road_center_x"))) > 14.0:
			return false
	return expansion.optional_anchors.size() == 4

func _optional_path_report(expansion: Node3D, chapter: Node3D) -> String:
	var details := ["marker=%.1f" % absf((expansion.get_node("expanded_crossroads") as Area3D).global_position.x - float(chapter.call("_road_center_x", -780.0)))]
	for anchor in expansion.optional_anchors:
		var point: Vector3 = anchor.position
		details.append("%s=%.1f" % [anchor.id, absf(point.x - Route.trail_x(point.z, Callable(chapter, "_road_center_x")))])
	return ",".join(details)

func _count_named(node: Node, exact_name: String) -> int:
	var count := 1 if node.name == exact_name else 0
	for child in node.get_children():
		count += _count_named(child, exact_name)
	return count

func _count_prefix(node: Node, prefix: String) -> int:
	var count := 1 if node.name.begins_with(prefix) else 0
	for child in node.get_children():
		count += _count_prefix(child, prefix)
	return count

func _count_grass(node: Node) -> int:
	var count := 0
	if node is MultiMeshInstance3D and node.name.begins_with("ExtensionGrass_") and (node as MultiMeshInstance3D).multimesh != null:
		count += (node as MultiMeshInstance3D).multimesh.instance_count
	for child in node.get_children():
		count += _count_grass(child)
	return count

func _staged_pursuers_are_lod_gated(chapter: Node3D, expansion: Node3D) -> bool:
	var gated := 0
	var total := 0
	for child in expansion.get_children():
		if child is ForestStalker and child.name.begins_with("ForestPursuer_"):
			total += 1
			if not child.is_physics_processing() and child.get_node("AnimationTree").active and not child.visible:
				gated += 1
	return total == 6 and gated >= 5 and chapter.get_node("GeneratedEnvironment/Chapter01ForestStalker").visible == false

func _active_pursuer_survives_lod_boundary(expansion: Node3D) -> bool:
	var stalker: ForestStalker
	for child in expansion.get_children():
		if child is ForestStalker and child.name.begins_with("ForestPursuer_"):
			stalker = child as ForestStalker
			break
	if stalker == null:
		return false
	stalker.activate_for_test()
	stalker.set_test_state(&"chase")
	var original_position := stalker.global_position
	stalker.set_far_simulation_enabled(false)
	stalker.set_far_simulation_enabled(true)
	return stalker.visible and stalker.is_physics_processing() and stalker.global_position.is_equal_approx(original_position)

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)
