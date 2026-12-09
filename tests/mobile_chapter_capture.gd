extends Node

const CHAPTER_1 := "res://scenes/chapters/chapter_01/chapter_01.tscn"

func _ready() -> void:
	SettingsManager._settings["mobile_control_preview"] = true
	var chapter := (load(CHAPTER_1) as PackedScene).instantiate()
	add_child(chapter)
	var deadline := Time.get_ticks_msec() + 90000
	while chapter.get("_startup_cover_layer") != null and Time.get_ticks_msec() < deadline:
		await get_tree().create_timer(0.25).timeout
	if chapter.get("_startup_cover_layer") != null:
		push_error("Chapter 1 did not finish building before mobile screenshot timeout")
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.0).timeout
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var controls := player.get_node("HUD/MobileTouchControls") as MobileTouchControls
	assert(controls.visible, "Windows preview controls should be visible in Chapter 1")
	await _capture(controls, Vector2i(1280, 720), "forest_normal_1280x720.png")
	player.acquire_flashlight()
	player.toggle_flashlight()
	await _capture(controls, Vector2i(1280, 720), "forest_flashlight_on_1280x720.png")
	controls.set_interaction_available(true)
	player.interaction_prompt.text = "UNLOCK BLACKWOOD GATE"
	await _capture(controls, Vector2i(1280, 720), "forest_interaction_1280x720.png")
	controls.set_interaction_available(false)
	player.interaction_prompt.text = ""
	player._toggle_inventory()
	await _capture(controls, Vector2i(1280, 720), "forest_inventory_1280x720.png")
	player._toggle_inventory()
	player.pause_menu.toggle_pause()
	await _capture(controls, Vector2i(1280, 720), "forest_pause_1280x720.png")
	player.pause_menu.call("_show_touch_settings")
	await _capture(controls, Vector2i(1280, 720), "forest_pause_touch_settings_1280x720.png")
	SettingsManager.set_preference("touch_layout_edit_mode", true)
	await get_tree().process_frame
	await _capture(controls, Vector2i(1280, 720), "forest_touch_layout_edit_1280x720.png")
	SettingsManager.set_preference("touch_layout_edit_mode", false)
	player.pause_menu.call("_build_menu")
	player.pause_menu.toggle_pause()
	await _capture(controls, Vector2i(1920, 1080), "forest_normal_1920x1080.png")
	await _capture(controls, Vector2i(2400, 1080), "forest_normal_2400x1080.png")
	SettingsManager._settings["mobile_control_preview"] = false
	print("MOBILE_CHAPTER_CAPTURE_PASS")
	get_tree().quit()

func _capture(controls: MobileTouchControls, size: Vector2i, filename: String) -> void:
	DisplayServer.window_set_size(size)
	await get_tree().process_frame
	await get_tree().process_frame
	controls.call("_refresh_layout")
	await get_tree().process_frame
	var output_dir := ProjectSettings.globalize_path("res://tests/mobile_screenshots")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(output_dir.path_join(filename))
	assert(error == OK, "Could not save " + filename)
