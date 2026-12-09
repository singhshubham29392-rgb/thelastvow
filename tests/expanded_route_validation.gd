extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	GameManager.start_new_game()
	var start := Time.get_ticks_msec()
	var chapter = load("res://scenes/chapters/chapter_01/chapter_01.tscn").instantiate()
	add_child(chapter)
	await get_tree().create_timer(12.0).timeout
	assert(chapter.expanded_forest != null)
	var route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
	var points: PackedVector3Array = route.sample_route(chapter._road_center_x, chapter._terrain_height)
	var length: float = route.length_of(points)
	print("EXPANDED_GEOMETRY length_m=%.2f samples=%d memory_bytes=%d startup_sample_ms=%d" % [
		length, points.size(), OS.get_static_memory_usage(), Time.get_ticks_msec() - start])
	assert(length > 1500.0 and length < 4000.0, "connected expanded centreline")
	assert(chapter.expanded_forest.chunks.size() == 15)
	assert(chapter.expanded_forest.active_chunks <= 4)
	assert(chapter.get_node("Pickups/CastleKeyOnMossyRock").position.z < -600.0)
	assert(chapter.get_node("CastleEntrance").position.z == route.END_Z)
	var space: PhysicsDirectSpaceState3D = chapter.get_world_3d().direct_space_state
	for index in range(0, points.size(), 5):
		var point := points[index]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * 5.0, point - Vector3.UP * 5.0, 1))
		assert(not hit.is_empty(), "terrain is continuous at %s" % point)
	assert(chapter.expanded_forest.clues.size() == 4, "cabin, checkpoint, crossroads and keeper clues are present")
	assert(chapter.expanded_forest.get_node_or_null("expanded_crossroads") != null, "the Four Paths marker is part of the route")
	var clue = chapter.expanded_forest.clues[0]
	clue.interact(chapter.player)
	assert(not GameManager.horror_flags.has(clue.flag), "remote clue interaction rejected")
	chapter.player.global_position = clue.global_position + Vector3(0, 0.1, 1)
	clue.interact(chapter.player)
	assert(GameManager.horror_flags.has(clue.flag), "clue progression persists")
	print("EXPANDED_ROUTE_VALIDATION_PASS")
	get_tree().quit()
