extends Node

const CHAPTER_SCENE := preload("res://scenes/chapters/chapter_01/chapter_01.tscn")
const CAPTURE_DIR := "res://tests/phase07_3_screenshots"

func _ready() -> void:
	call_deferred("_capture_sequence")

func _capture_sequence() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var chapter := CHAPTER_SCENE.instantiate()
	get_tree().root.add_child(chapter)
	for _frame in 900:
		if chapter._startup_cover_layer == null:
			break
		await get_tree().process_frame
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var stalker := chapter.get_node("GeneratedEnvironment/Chapter01ForestStalker") as ForestStalker
	var camera := player.get_node("Head/Camera3D") as Camera3D
	var camera_z := 17.0
	var monster_z := 8.0
	var camera_x: float = chapter._road_center_x(camera_z)
	var monster_x := camera_x
	player.global_position = Vector3(camera_x, chapter._terrain_height(camera_x, camera_z) + 0.04, camera_z)
	player.rotation.y = 0.0
	player.head.rotation.x = 0.0
	player.acquire_flashlight()
	player.toggle_flashlight(true)
	camera.current = true
	stalker.global_position = Vector3(monster_x, chapter._terrain_height(monster_x, monster_z) + 0.04, monster_z)
	stalker.configure(player, [])
	stalker.activate_for_test()
	stalker.look_at(player.global_position + Vector3.UP, Vector3.UP)
	print("PHASE07_VISUAL_TARGET player=%s stalker=%s visible=%s model=%s" % [player.global_position, stalker.global_position, stalker.visible, stalker.get_node("Visual/ZombieIdleRig").name])
	for animation in [&"idle", &"walk", &"run", &"attack_secondary"]:
		stalker.play_animation_for_test(animation)
		await get_tree().create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var output := "%s/stalker_%s.png" % [CAPTURE_DIR, animation]
		var error := image.save_png(ProjectSettings.globalize_path(output))
		print("PHASE07_SCREENSHOT:%s:%s:%dx%d" % [output, error_string(error), image.get_width(), image.get_height()])
	chapter.queue_free()
	await get_tree().process_frame
	get_tree().quit()
