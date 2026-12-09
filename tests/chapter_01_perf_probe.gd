extends SceneTree
## Samples Chapter 1 from the crash-site camera after the forest has finished building.
## Prints visible triangles, draw calls, and FPS. Does not change the level.

func _initialize() -> void:
	print("PERF_PROBE_START")
	call_deferred("_sample")

func _sample() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var chapter := (load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene).instantiate()
	root.add_child(chapter)
	await chapter.ready
	await process_frame
	await process_frame
	var viewport := root.get_viewport()
	var rid := viewport.get_viewport_rid()
	var frames := 60
	var fps_sum := 0.0
	var tri_sum := 0
	var draw_sum := 0
	var shadow_draw_sum := 0
	var shadow_tri_sum := 0
	var process_ms_sum := 0.0
	var physics_ms_sum := 0.0
	for _i in frames:
		await process_frame
		fps_sum += Engine.get_frames_per_second()
		process_ms_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics_ms_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		tri_sum += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		draw_sum += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		shadow_tri_sum += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		shadow_draw_sum += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var counts := _count_multimesh(chapter)
	print("PERF_RENDERER %s" % ProjectSettings.get_setting("renderer/rendering_method"))
	print("PERF_QUALITY baseline")
	print("PERF_VISIBLE_TRIS %d" % int(tri_sum / frames))
	print("PERF_VISIBLE_DRAWS %d" % int(draw_sum / frames))
	print("PERF_SHADOW_TRIS %d" % int(shadow_tri_sum / frames))
	print("PERF_SHADOW_DRAWS %d" % int(shadow_draw_sum / frames))
	print("PERF_FPS %.1f" % (fps_sum / frames))
	print("PERF_CPU_PROCESS_MS %.2f" % (process_ms_sum / frames))
	print("PERF_CPU_PHYSICS_MS %.2f" % (physics_ms_sum / frames))
	print("PERF_RENDER_OBJECTS %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	print("PERF_TEXTURE_MEMORY_BYTES %d" % int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	print("PERF_VIDEO_MEMORY_BYTES %d" % int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	print("PERF_MULTIMESH %d INSTANCES %d" % [counts.x, counts.y])
	quit()

func _count_multimesh(node: Node) -> Vector2i:
	var counts := Vector2i.ZERO
	if node is MultiMeshInstance3D:
		counts.x += 1
		var multi := (node as MultiMeshInstance3D).multimesh
		if multi != null:
			counts.y += multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count
	for child in node.get_children():
		counts += _count_multimesh(child)
	return counts
