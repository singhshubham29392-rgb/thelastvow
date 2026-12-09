extends Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SettingsManager._settings["mobile_control_preview"] = true
	GameManager.start_new_game()
	var level := (load("res://scenes/player/PlayerTest.tscn") as PackedScene).instantiate()
	add_child(level)
	await get_tree().process_frame
	await get_tree().process_frame
	var player := level.get_node("Player") as FirstPersonPlayer
	var controls := player.get_node("HUD/MobileTouchControls") as MobileTouchControls
	assert(controls != null and controls.visible, "Windows development preview should show the real touch HUD")
	if DisplayServer.get_name() != "headless":
		await _capture_layout(controls, Vector2i(1280, 720), "normal_1280x720.png")
		player.acquire_flashlight()
		player.toggle_flashlight()
		await _capture_layout(controls, Vector2i(1280, 720), "flashlight_on_1280x720.png")
		controls.set_interaction_available(true)
		player.interaction_prompt.text = "PICK UP CASTLE KEY"
		await _capture_layout(controls, Vector2i(1280, 720), "interaction_1280x720.png")
		controls.set_interaction_available(false)
		player.interaction_prompt.text = ""
		player._toggle_inventory()
		await _capture_layout(controls, Vector2i(1280, 720), "inventory_1280x720.png")
		player._toggle_inventory()
		player.pause_menu.toggle_pause()
		await _capture_layout(controls, Vector2i(1280, 720), "pause_1280x720.png")
		player.pause_menu.call("_show_touch_settings")
		await _capture_layout(controls, Vector2i(1280, 720), "pause_touch_settings_1280x720.png")
		SettingsManager.set_preference("touch_layout_edit_mode", true)
		await _capture_layout(controls, Vector2i(1280, 720), "touch_layout_edit_1280x720.png")
		SettingsManager.set_preference("touch_layout_edit_mode", false)
		player.pause_menu.call("_build_menu")
		player.pause_menu.toggle_pause()
		await _capture_layout(controls, Vector2i(1920, 1080), "normal_1920x1080.png")
		await _capture_layout(controls, Vector2i(2400, 1080), "normal_2400x1080.png")
		DisplayServer.window_set_size(Vector2i(1280, 720))
		await get_tree().process_frame
	SettingsManager.set_preference("touch_layout_edit_mode", true)
	var layout_start: Vector2 = controls.get("_joystick_center")
	controls.call("_begin_touch", 10, layout_start)
	controls.call("_update_touch", 10, layout_start + Vector2(92, -44))
	controls.call("_release_touch", 10)
	var saved_layout: Dictionary = SettingsManager.get_all_settings().get("touch_layout_positions", {})
	assert(saved_layout.has("joystick"), "Touch layout edit should save the joystick's normalized phone position")
	assert((player.get("_touch_move_vector") as Vector2).is_zero_approx(), "Moving controls in layout mode must not move the player")
	for action in ["interact", "inventory", "medical", "flashlight", "sprint", "crouch", "pause"]:
		var action_rects: Dictionary = controls.get("_action_rects")
		var action_center: Vector2 = (action_rects[StringName(action)] as Rect2).get_center()
		controls.call("_begin_touch", 10, action_center)
		controls.call("_update_touch", 10, action_center + Vector2(12, -8))
		controls.call("_release_touch", 10)
		var saved_positions: Dictionary = SettingsManager.get_all_settings().get("touch_layout_positions", {})
		assert(saved_positions.has(action), "Layout editor should save the position of " + action)
	var done_rect: Rect2 = controls.get("_layout_done_rect")
	controls.call("_begin_touch", 10, done_rect.get_center())
	assert(not bool(SettingsManager.get_all_settings().get("touch_layout_edit_mode")), "On-screen Done should exit layout mode")
	SettingsManager.set_preference("touch_layout_positions", {})
	controls.call("_refresh_layout")
	var center: Vector2 = controls.get("_joystick_center")
	var radius := float(controls.get("_joystick_radius"))
	controls.call("_begin_touch", 11, center)
	controls.call("_update_touch", 11, center + Vector2(0, -radius * 0.62))
	var movement: Vector2 = player.get("_touch_move_vector")
	assert(movement.y < -0.45 and movement.y > -0.8, "Analog joystick up should produce analog forward movement")
	controls.call("_begin_touch", 22, Vector2(controls.get_viewport_rect().size.x * 0.82, controls.get_viewport_rect().size.y * 0.45))
	controls.call("_update_touch", 22, Vector2(controls.get_viewport_rect().size.x * 0.82 + 76, controls.get_viewport_rect().size.y * 0.45 - 28))
	assert(absf(player.rotation.y) > 0.01 and absf(player.get_node("Head").rotation.x) > 0.001, "Independent right-side touch should rotate yaw and pitch while the joystick remains held")
	controls.call("_release_touch", 11)
	assert((player.get("_touch_move_vector") as Vector2).is_zero_approx(), "Releasing the movement finger must immediately clear joystick input")
	assert(controls.get("_look_id") == 22, "Releasing one finger must not cancel the other tracked finger")
	var button_rects: Dictionary = controls.get("_action_rects")
	SettingsManager._settings["sprint_toggle"] = false
	controls.call("_begin_touch", 33, (button_rects[&"sprint"] as Rect2).get_center())
	assert(bool(player.get("_touch_sprint_held")), "Sprint touch should hold sprint while pressed")
	controls.call("_release_touch", 33)
	assert(not bool(player.get("_touch_sprint_held")), "Sprint must release without sticking")
	player.acquire_flashlight()
	var yaw_before_button := player.rotation.y
	controls.call("_begin_touch", 44, (button_rects[&"flashlight"] as Rect2).get_center())
	assert(not player.flashlight_on, "Flashlight action icon should toggle the existing light")
	assert(is_equal_approx(player.rotation.y, yaw_before_button), "Touching an action icon must not rotate the camera")
	controls.call("_release_touch", 44)
	player.take_damage(50.0)
	GameManager.add_item("medical_kit")
	controls.queue_redraw()
	controls.call("_begin_touch", 55, (button_rects[&"medical"] as Rect2).get_center())
	assert(is_equal_approx(player.health, 95.0) and not GameManager.has_item("medical_kit"), "Medical kit action should heal and consume one existing inventory item")
	controls.call("_release_touch", 55)
	controls.call("_begin_touch", 66, (button_rects[&"inventory"] as Rect2).get_center())
	assert(player.inventory_panel.visible, "Inventory action should open the existing inventory panel")
	controls.call("_release_touch", 66)
	controls.call("_begin_touch", 66, (button_rects[&"inventory"] as Rect2).get_center())
	assert(not player.inventory_panel.visible, "Inventory action should close the existing panel")
	controls.call("_release_touch", 66)
	controls.call("_begin_touch", 77, (button_rects[&"crouch"] as Rect2).get_center())
	assert(player.is_crouching, "Crouch icon should use the existing crouch controller")
	controls.call("_release_touch", 77)
	player._set_crouching(false)
	assert(not player.is_crouching, "Standing should restore when overhead clearance is available")
	controls.call("_begin_touch", 88, (button_rects[&"pause"] as Rect2).get_center())
	assert(get_tree().paused and player.pause_menu.visible, "Pause icon should pause gameplay and show the pause menu")
	var pause_stack := player.pause_menu.get("_stack") as VBoxContainer
	var touch_settings_button: Button
	for child in pause_stack.get_children():
		if child is Button and (child as Button).text == "TOUCH CONTROL SETTINGS":
			touch_settings_button = child as Button
	assert(touch_settings_button != null, "Pause menu should expose in-game touch settings")
	touch_settings_button.pressed.emit()
	assert((pause_stack.get_child(0) as Label).text == "TOUCH CONTROLS", "Pause menu should open live touch customization")
	var layout_button_found := false
	var size_row: HBoxContainer
	for child in pause_stack.get_children():
		if child is Button and (child as Button).text == "MOVE BUTTONS ON SCREEN":
			layout_button_found = true
		if child is HBoxContainer and child.get_child_count() > 1 and child.get_child(0) is Label and (child.get_child(0) as Label).text == "Joystick size":
			size_row = child as HBoxContainer
	assert(layout_button_found, "Touch settings should expose the on-screen drag layout editor")
	var size_slider := size_row.get_child(1) as HSlider
	size_slider.value = 1.2
	assert(is_equal_approx(float(SettingsManager.get_all_settings().get("touch_joystick_size")), 1.2), "Paused touch settings should update joystick size immediately")
	player.pause_menu.call("_reset_touch_settings")
	player.pause_menu.call("_build_menu")
	player.pause_menu.toggle_pause()
	assert(not get_tree().paused and not player.pause_menu.visible, "Resume should restore gameplay")
	controls.call("_begin_touch", 99, center)
	controls.call("_update_touch", 99, center + Vector2(0, -radius * 0.6))
	player._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(get_tree().paused and (player.get("_touch_move_vector") as Vector2).is_zero_approx(), "Application focus loss should clear touches and pause safely")
	player.pause_menu.toggle_pause()
	assert(not get_tree().paused, "Android resume is manual from the pause overlay")
	controls.clear_active_inputs()
	assert((controls.get("_touches") as Dictionary).is_empty(), "Touch cleanup should release all independently tracked finger IDs")
	SettingsManager._settings["mobile_control_preview"] = false
	SettingsManager._settings["touch_sensitivity"] = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("MOBILE_CONTROLS_TEST_PASS: analog joystick, independent multitouch look, per-ID release, action icons, sprint, crouch, flashlight, medical kit, inventory, pause, focus loss and cleanup")
	level.queue_free()
	await get_tree().process_frame
	get_tree().quit()

func _capture_layout(controls: MobileTouchControls, size: Vector2i, filename: String) -> void:
	DisplayServer.window_set_size(size)
	await get_tree().process_frame
	await get_tree().process_frame
	controls.call("_refresh_layout")
	await get_tree().process_frame
	var output_dir := ProjectSettings.globalize_path("res://tests/mobile_screenshots")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(output_dir.path_join(filename))
	assert(error == OK, "Mobile preview screenshot should save: " + filename)
