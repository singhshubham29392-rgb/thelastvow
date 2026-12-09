extends Node
## Smoke validation for Chapter 1 scene composition and core playable progression.

const CHAPTER_SCENE := "res://scenes/chapters/chapter_01/chapter_01.tscn"
const EXPECTED_MAIN := "res://scenes/ui/SplashScreen.tscn"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene", "") == EXPECTED_MAIN, "F5 launches the creator splash before the main menu")
	assert(load("res://scenes/ui/MainMenu.tscn") is PackedScene, "splash has a main menu destination")
	var packed := load(CHAPTER_SCENE) as PackedScene
	assert(packed != null, "Chapter 1 scene loads")
	if packed == null:
		get_tree().quit(1)
		return
	var chapter := packed.instantiate()
	get_tree().root.add_child(chapter)
	while chapter.get("journey") == null:
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	assert(HorrorDirector._anchors.size() >= 25, "the forest horror director covers the full level with at least 25 terrain-derived encounter anchors")
	var active_stalker := chapter.get_node_or_null("GeneratedEnvironment/Chapter01ForestStalker") as ForestStalker
	var stalker_navigation := chapter.get_node_or_null("GeneratedEnvironment/ForestStalkerNavigation") as NavigationRegion3D
	assert(active_stalker != null and active_stalker.has_required_animation_clips(), "one active stalker uses the ten-clip imported animation library")
	assert(active_stalker != null and not active_stalker.visible and active_stalker.ai_state == &"dormant", "stalker remains concealed during the wreck tutorial")
	assert(stalker_navigation != null and stalker_navigation.navigation_mesh.get_polygon_count() == 784, "stalker uses a coarse static navigation mesh generated from sampled Chapter 1 terrain")
	if active_stalker != null and stalker_navigation != null:
		var patrol_point: Vector3 = active_stalker.patrol_points[active_stalker.patrol_points.size() - 1]
		var route := NavigationServer3D.map_get_path(stalker_navigation.get_navigation_map(), active_stalker.global_position, patrol_point, true)
		assert(route.size() > 1, "stalker navigation can reach a later forest patrol point")
	assert(HorrorDirector._zones.size() == HorrorDirector._anchors.size(), "each horror region uses a lightweight spatial Area3D trigger")
	assert(HorrorDirector._monster_scene != null, "the compatible imported monster FBX is available for rare scripted appearances")
	var monster_report := {"triangles": 0, "mesh_nodes": 0, "skeletons": 0, "animations": []}
	if HorrorDirector._monster_scene != null:
		var monster_instance := HorrorDirector._monster_scene.instantiate()
		_inspect_horror_model(monster_instance, monster_report)
		assert(int(monster_report.triangles) > 0, "the imported horror FBX contains visible mesh geometry")
		print("HORROR_MONSTER_ASSET:%s" % JSON.stringify(monster_report))
		monster_instance.free()
	var event_ids: Dictionary = {}
	for category_cues in HorrorDirector.CUE_POOLS.values():
		for cue in category_cues:
			assert(not event_ids.has(cue.id), "horror cue IDs are unique")
			event_ids[cue.id] = true
			assert(str(cue.get("audio", "")).is_empty() or AudioManager.AUDIO_REGISTRY.has(str(cue.audio)), "event audio key is registered: %s" % str(cue.get("audio", "")))
	assert(event_ids.size() >= 20, "the runtime horror library has at least 20 distinct event types")
	var map_report: Array[Dictionary] = []
	for anchor in HorrorDirector._anchors:
		var point: Vector3 = anchor.position
		map_report.append({"id": anchor.id, "region": anchor.category, "x": snappedf(point.x, 0.01), "y": snappedf(point.y, 0.01), "z": snappedf(point.z, 0.01)})
	print("FOREST_HORROR_ANCHOR_MAP:%s" % JSON.stringify(map_report))
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var terrain_body := chapter.get_node_or_null("GeneratedEnvironment/TerrainCollision") as StaticBody3D
	assert(player != null and player.is_on_floor(), "player settles onto terrain collision")
	assert(terrain_body != null and terrain_body.get_child(0).shape is HeightMapShape3D, "terrain has HeightMap collision")
	_assert_world_boundary(chapter, player)
	assert(chapter.get_node_or_null("GeneratedEnvironment/UnevenForestSoil") is MeshInstance3D, "terrain mesh is generated")
	assert(chapter.get_node_or_null("GeneratedEnvironment/KhushiCrashSiteCar") != null, "one repaired crash car is present")
	var key_ground_position := chapter.get_node("Pickups/CastleKeyOnMossyRock") as Node3D
	assert(absf(key_ground_position.global_position.y - chapter._terrain_height(key_ground_position.global_position.x, key_ground_position.global_position.z) - 0.015) < 0.02, "castle key pickup root is grounded on the terrain")
	assert(chapter.get_node_or_null("GeneratedEnvironment/AddedMudPuddleRoadPatch") is MeshInstance3D, "new muddy puddle geometry is used as a road-only overlay")
	assert(chapter.get_node_or_null("GeneratedEnvironment/ContinuousRoadMudWash") is MeshInstance3D, "muddy surface follows the complete road without adding collision")
	assert(_count_named_nodes(chapter, "RoadWetMudPatch_") >= 8, "wet road mud is placed across the route")
	assert(_count_named_nodes(chapter, "VisibleForestGrassCell_") >= 75, "the single grass type is spatially batched across the whole forest")
	assert(_count_grass_cell_instances(chapter) >= 70000, "dense long grass covers the full forest before the player starts")
	assert(_grass_cell_uses_imported_texture(chapter), "the forest grass cells retain the selected imported grass texture")
	assert(_count_named_nodes(chapter, "ForestGrassPatches") == 0 and _count_named_nodes(chapter, "ForestGrassClumps") == 0 and _count_named_nodes(chapter, "LowPolyGrass_") == 0, "only the selected grass type is used in Chapter 1")
	assert(_nearest_grass_cell_distance(chapter, player) <= 16.0, "a grass cell is fully within visibility range near the starting camera, including Low preset")
	var flashlight := chapter.get_node_or_null("Pickups/FlashlightByWreck") as CollectiblePickup
	var medkit := chapter.get_node_or_null("Pickups/MedicalKitBesideWreck") as CollectiblePickup
	var key := chapter.get_node_or_null("Pickups/CastleKeyOnMossyRock") as CollectiblePickup
	assert(flashlight != null and medkit != null and key != null, "flashlight, medical kit and castle key pickups are present")
	assert(flashlight.global_position.distance_to(chapter._car_position) < 1.0, "flashlight is positioned on the wreck")
	assert(medkit.global_position.distance_to(chapter._car_position) < 9.0 and key.global_position.z == -1085.0, "medical kit remains at wreck; original key now belongs to the expanded search")
	var gate := chapter.get_node_or_null("CastleEntrance/BlackwoodCastleEntrance") as CastleEntranceGate
	assert(gate != null and not gate.is_unlocked and not gate.is_open, "actual Blackwood gate starts locked and closed")
	assert(_count_multimesh_nodes(chapter) >= 8, "vegetation is instanced in MultiMesh batches")
	assert(chapter.get_node_or_null("GeneratedEnvironment/CastleRoadsideBarrierCollision") is StaticBody3D, "boulder rows have solid side barrier collision")
	assert(player.global_position.distance_to(chapter._car_position) < 20.0, "player starts near the crash site")
	_assert_route_walkable(chapter, player, terrain_body)
	var tree_collisions := _count_named_nodes(chapter, "TreeTrunkCollision_")
	assert(tree_collisions >= 1200, "all reachable normal and full-map leafy tree trunks have simple collision (found %d)" % tree_collisions)
	assert(_count_named_nodes(chapter, "GreenForestTree_") >= 4, "two textured green tree variants are batched into map-wide MultiMeshes")
	assert(_has_only_simple_tree_collisions(chapter), "tree colliders are simple cylinders grouped under StaticBody3D cells")
	_assert_each_stylized_tree_blocks_player(chapter, player)
	assert(chapter._current_objective == "Search the wreck for a flashlight.", "initial objective matches missing inventory")
	flashlight.interact(player)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(GameManager.has_item("flashlight") and chapter._current_objective == "Search the wreck for a medical kit.", "flashlight pickup persists and advances only to the next required item")
	medkit.interact(player)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(GameManager.has_item("medical_kit") and chapter._current_objective == "Follow the forest trail and investigate the abandoned survey cabin.", "medical kit pickup advances to cabin investigation")
	var cabin_map := chapter.get_node("ExpandedForest/expanded_cabin_map") as Area3D
	player.global_position = cabin_map.global_position
	cabin_map.call("interact", player)
	await get_tree().process_frame
	assert(GameManager.horror_flags.has("expanded_cabin_map") and chapter._current_objective == "Find the quarantine checkpoint and its forest detour.", "cabin clue advances objective only when investigated")
	var checkpoint_log := chapter.get_node("ExpandedForest/expanded_checkpoint_log") as Area3D
	player.global_position = checkpoint_log.global_position
	checkpoint_log.call("interact", player)
	await get_tree().process_frame
	assert(GameManager.horror_flags.has("expanded_checkpoint_log") and chapter._current_objective == "Reach the four paths and follow the survey line marker.", "quarantine clue advances to the four-path survey junction")
	var crossroads_marker := chapter.get_node("ExpandedForest/expanded_crossroads") as Area3D
	player.global_position = crossroads_marker.global_position
	crossroads_marker.call("interact", player)
	await get_tree().process_frame
	assert(GameManager.horror_flags.has("expanded_crossroads") and chapter._current_objective == "Read the keeper's last note beyond the quarantine zone.", "four-path clue advances toward the keeper's note")
	var keeper_note := chapter.get_node("ExpandedForest/expanded_key_trail") as Area3D
	player.global_position = keeper_note.global_position
	keeper_note.call("interact", player)
	await get_tree().process_frame
	assert(GameManager.horror_flags.has("expanded_key_trail") and chapter._current_objective == "Search beyond the survey shelter for the castle key.", "keeper note is recorded before the remote key becomes the active search")
	assert(key.global_position.distance_to(chapter._car_position) > 900.0, "castle key is placed in the survey trail search area, not beside the wreck")
	player.global_position = key.global_position
	key.interact(player)
	await get_tree().process_frame
	assert(GameManager.horror_flags.has("chapter_01_castle_key_event"), "castle key starts its unique one-time horror event")
	chapter._update_story_objective()
	assert(GameManager.has_item("castle_key") and chapter._current_objective == "Follow the old road to Blackwood Castle.", "key pickup persists and unlock objective remains gated by proximity")
	player.global_position = gate.global_position + Vector3(0, 0, 20)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(chapter._current_objective == "Unlock the Blackwood entrance and cross the gate.", "entrance objective appears only after all items are collected and gate is near")
	gate.interact(player)
	assert(gate.is_unlocked and gate.is_open, "collected castle key unlocks and opens the main gate")
	HorrorDirector.on_castle_gate_opened()
	assert(GameManager.horror_flags.has("chapter_01_castle_gate_event"), "opening the castle entrance starts and persists its one-time horror encounter")
	var previous_preset := SettingsManager.get_graphics_preset()
	for preset in ["low", "medium", "high"]:
		SettingsManager.apply_settings({"graphics_quality": preset})
		assert(SettingsManager.get_graphics_preset() == StringName(preset), "graphics preset %s applies" % preset)
	SettingsManager.apply_settings({"graphics_quality": str(previous_preset)})
	print("CHAPTER_01_RUNTIME_PASS: F5 scene, terrain and player grounding, wreck pickups/objective order, key-gated entrance, collision barriers and instanced vegetation")
	chapter.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	# Release test-owned MP3 playback streams before the validation process exits.
	for audio_node in AudioManager.get_children():
		if audio_node is AudioStreamPlayer or audio_node is AudioStreamPlayer3D:
			audio_node.stop()
			audio_node.stream = null
			audio_node.free()
	AudioManager._ambience_layers.clear()
	AudioManager._looping_sfx.clear()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()

func _count_multimesh_nodes(node: Node) -> int:
	var count := 1 if node is MultiMeshInstance3D else 0
	for child in node.get_children():
		count += _count_multimesh_nodes(child)
	return count

func _inspect_horror_model(node: Node, report: Dictionary) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		report.mesh_nodes = int(report.mesh_nodes) + 1
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface_index in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface_index)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			report.triangles = int(report.triangles) + (indices.size() if not indices.is_empty() else vertices.size()) / 3
	if node is Skeleton3D:
		report.skeletons = int(report.skeletons) + 1
	if node is AnimationPlayer:
		for animation_name in (node as AnimationPlayer).get_animation_list():
			if animation_name != "RESET": report.animations.append(str(animation_name))
	for child in node.get_children():
		_inspect_horror_model(child, report)

func _count_named_nodes(node: Node, prefix: String) -> int:
	var count := 1 if node.name.begins_with(prefix) else 0
	for child in node.get_children():
		count += _count_named_nodes(child, prefix)
	return count

func _nearest_grass_cell_distance(node: Node, player: Node3D) -> float:
	var nearest := INF
	if node is MultiMeshInstance3D and node.name.begins_with("VisibleForestGrassCell_"):
		nearest = (node as Node3D).global_position.distance_to(player.global_position)
	for child in node.get_children():
		nearest = minf(nearest, _nearest_grass_cell_distance(child, player))
	return nearest

func _count_grass_cell_instances(node: Node) -> int:
	var count := 0
	if node is MultiMeshInstance3D and node.name.begins_with("VisibleForestGrassCell_"):
		var batch := node as MultiMeshInstance3D
		if batch.multimesh != null:
			count += batch.multimesh.instance_count
	for child in node.get_children():
		count += _count_grass_cell_instances(child)
	return count

func _grass_cell_uses_imported_texture(node: Node) -> bool:
	if node is MultiMeshInstance3D and node.name.begins_with("VisibleForestGrassCell_"):
		var batch := node as MultiMeshInstance3D
		if batch.multimesh != null and batch.multimesh.mesh != null:
			for surface_index in batch.multimesh.mesh.get_surface_count():
				var material := batch.multimesh.mesh.surface_get_material(surface_index) as StandardMaterial3D
				if material != null and material.albedo_texture != null:
					return true
	for child in node.get_children():
		if _grass_cell_uses_imported_texture(child):
			return true
	return false

func _has_only_simple_tree_collisions(node: Node) -> bool:
	if node.name.begins_with("TreeTrunkCollision_"):
		if not node is CollisionShape3D or not (node as CollisionShape3D).shape is CylinderShape3D or not node.get_parent() is StaticBody3D:
			return false
	for child in node.get_children():
		if not _has_only_simple_tree_collisions(child):
			return false
	return true

func _assert_each_stylized_tree_blocks_player(chapter: Node3D, player: FirstPersonPlayer) -> void:
	var space := player.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	for tree_index in 14:
		var name := "TreeTrunkCollision_%04d" % tree_index
		var collision := _find_named_node(chapter, name) as CollisionShape3D
		assert(collision != null, "stylized model %d has a generated trunk collider" % (tree_index / 2 + 1))
		if collision == null:
			continue
		assert(collision.scale.x > 0.6 and collision.scale.x < 1.3 and is_equal_approx(collision.scale.x, collision.scale.y), "stylized model %d collider follows its instance scale" % (tree_index / 2 + 1))
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform = Transform3D(Basis.IDENTITY, collision.global_position)
		query.collision_mask = 1
		query.exclude = [player.get_rid()]
		var contacts := space.intersect_shape(query, 32)
		var collider_found := false
		for contact in contacts:
			collider_found = collider_found or contact.get("collider") == collision.get_parent()
		assert(collider_found, "stylized model %d blocks the player with a simple collider" % (tree_index / 2 + 1))

func _find_named_node(node: Node, target_name: String) -> Node:
	if node.name == target_name:
		return node
	for child in node.get_children():
		var found := _find_named_node(child, target_name)
		if found != null:
			return found
	return null

func _assert_route_walkable(chapter: Node3D, player: FirstPersonPlayer, terrain_body: StaticBody3D) -> void:
	var space := player.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	var route_start_z: float = player.global_position.z
	# Preserve the original forest's five-lane clearance regression. The expansion
	# has an authored blocked road/detour, tested separately by controller traversal.
	var route_end_z := -109.0
	for step in range(0, 33):
		var z := lerpf(route_start_z, route_end_z, float(step) / 32.0)
		for lane_offset in [-2.5, -1.25, 0.0, 1.25, 2.5]:
			var x: float = chapter._road_center_x(z) + lane_offset
			var ground: float = chapter._terrain_height(x, z)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, ground + 8.0, z), Vector3(x, ground - 4.0, z), 1, [player.get_rid()])
			var hit := space.intersect_ray(ray)
			var hit_name := str((hit.get("collider") as Node).name) if not hit.is_empty() else "<no collider>"
			assert(not hit.is_empty() and hit.get("collider") == terrain_body, "continuous terrain support at road sample x=%.1f z=%.1f (hit %s)" % [x, z, hit_name])
			var shape_query := PhysicsShapeQueryParameters3D.new()
			shape_query.shape = capsule
			shape_query.transform = Transform3D(Basis.IDENTITY, Vector3(x, ground + 1.12, z))
			shape_query.collision_mask = 1
			shape_query.exclude = [player.get_rid()]
			var blockers := space.intersect_shape(shape_query, 16)
			for blocker in blockers:
				assert(blocker.get("collider") == terrain_body, "road walking lane is not blocked at x=%.1f z=%.1f" % [x, z])
	assert(route_end_z < route_start_z, "walkable road samples extend from the start toward the castle gate")

func _assert_world_boundary(chapter: Node3D, player: FirstPersonPlayer) -> void:
	var boundary := chapter.get_node_or_null("GeneratedEnvironment/WorldBoundaryCollision") as StaticBody3D
	assert(boundary != null and boundary.get_child_count() == 30, "original three edges retained; south edge opens into extension")
	if boundary == null:
		return
	for child in boundary.get_children():
		assert(child is CollisionShape3D and (child as CollisionShape3D).shape is BoxShape3D, "world boundary uses simple box collision")
	var saved_transform := player.global_transform
	var test_x := 121.0
	var test_z := 0.0
	player.global_position = Vector3(test_x, chapter._terrain_height(test_x, test_z) + 0.04, test_z)
	var collision := player.move_and_collide(Vector3(5.0, 0.0, 0.0), true)
	assert(collision != null and collision.get_collider() == boundary, "player cannot move through the world edge")
	player.global_transform = saved_transform
