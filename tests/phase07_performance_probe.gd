extends Node
## Windows renderer probe: compare the same Chapter 1 camera with the new stalker
## dormant and then active. This is not a substitute for Android device profiling.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var chapter := (load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene).instantiate()
	add_child(chapter)
	for _frame in 900:
		if chapter._startup_cover_layer == null:
			break
		await get_tree().process_frame
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var stalker := chapter.get_node("GeneratedEnvironment/Chapter01ForestStalker") as ForestStalker
	var stalker_position := stalker.global_position
	player.global_position = stalker_position + Vector3(0.0, 0.0, 7.0)
	player.rotation.y = PI
	player.head.rotation.x = 0.0
	player.get_node("Head/Camera3D").current = true
	await get_tree().process_frame
	await _sample("DORMANT", chapter, 120)
	stalker.activate_for_test()
	stalker.set_test_state(&"chase")
	await get_tree().process_frame
	await _sample("ACTIVE_CHASE", chapter, 120)
	print("PHASE07_RENDERER %s quality=%s viewport=%s" % [ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"), SettingsManager.get_graphics_preset(), get_viewport().get_visible_rect().size])
	get_tree().quit()

func _sample(label: String, chapter: Node3D, frames: int) -> void:
	var viewport_rid := get_viewport().get_viewport_rid()
	var fps_sum := 0.0
	var process_sum := 0.0
	var physics_sum := 0.0
	var visible_primitives := 0
	var draw_calls := 0
	var shadow_primitives := 0
	var shadow_draw_calls := 0
	for _frame in frames:
		await get_tree().process_frame
		fps_sum += Engine.get_frames_per_second()
		process_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		visible_primitives += RenderingServer.viewport_get_render_info(viewport_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		draw_calls += RenderingServer.viewport_get_render_info(viewport_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		shadow_primitives += RenderingServer.viewport_get_render_info(viewport_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		shadow_draw_calls += RenderingServer.viewport_get_render_info(viewport_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("PHASE07_PERF_%s frames=%d fps=%.1f cpu_ms=%.2f physics_ms=%.2f visible_primitives=%d draw_calls=%d shadow_primitives=%d shadow_draws=%d render_objects=%d texture_bytes=%d video_bytes=%d" % [
		label, frames, fps_sum / frames, process_sum / frames, physics_sum / frames,
		visible_primitives / frames, draw_calls / frames, shadow_primitives / frames, shadow_draw_calls / frames,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
	])
