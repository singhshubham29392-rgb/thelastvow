extends Control

const INTRO := "res://scenes/cinematics/IntroCinematic.tscn"
const CHAPTERS := [
	["CHAPTER I — THE FORGOTTEN ROAD", "chapter_01"],
	["CHAPTER II — THE WEDDING THAT NEVER HAPPENED", "chapter_02"],
	["CHAPTER III — BENEATH THE CASTLE", "chapter_03"],
	["CHAPTER IV — THE DEAD TOWN", "chapter_04"],
	["CHAPTER V — THE KEEPER OF DEATH", "chapter_05"],
	["CHAPTER VI — UNTIL DEATH DO US PART", "chapter_06"],
]
var _busy := false
var _panel: VBoxContainer
var _background: TextureRect
var _logo: TextureRect
var _status: Label

func _ready() -> void:
	_build_background()
	_build_menu()
	AudioManager.play_ambience_layer("wind", "Ambience", -24.0, 1.4)
	AudioManager.play_ambience_layer("heavy_rain", "Ambience", -30.0, 1.4)
	AudioManager.play_ambience_layer("suspense", "Ambience", -31.0, 1.4)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	for key in ["wind", "heavy_rain", "suspense"]:
		AudioManager.stop_ambience_layer(key, 0.35)

func _build_background() -> void:
	var world := SubViewport.new()
	world.name = "MenuWorld"
	world.size = Vector2i(960, 540)
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world.transparent_bg = false
	var scene := Node3D.new()
	world.add_child(scene)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.012, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.14, 0.17, 0.24)
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color(0.035, 0.045, 0.062)
	env.fog_density = 0.012
	environment.environment = env
	scene.add_child(environment)
	var ground := MeshInstance3D.new()
	ground.name = "WetForestGround"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(140, 140)
	ground.mesh = ground_mesh
	var mud := load("res://materials/terrain_mud.tres") as StandardMaterial3D
	if mud:
		var wet_mud := mud.duplicate() as StandardMaterial3D
		wet_mud.roughness = 0.58
		wet_mud.uv1_scale = Vector3(12, 12, 1)
		ground.material_override = wet_mud
	scene.add_child(ground)
	var gate_scene := load("res://scenes/interactables/CastleEntranceGate.tscn") as PackedScene
	if gate_scene:
		var gate := gate_scene.instantiate()
		gate.name = "BlackwoodGate"
		gate.position = Vector3(0, 0, -12)
		gate.scale = Vector3(1.6, 1.6, 1.6)
		scene.add_child(gate)
	var tree_scene := load("res://scenes/environment/trees/StylizedTree.tscn") as PackedScene
	if tree_scene:
		for i in 14:
			var tree := tree_scene.instantiate()
			tree.position = Vector3((float(i % 2) * 2.0 - 1.0) * (4.0 + float(i / 2) * 1.1), 0, -2.0 - float(i / 2) * 3.8)
			tree.scale = Vector3.ONE * 1.7
			scene.add_child(tree)
	var castle_path := "res://assets/mobile/Hohenzollern_Castle_mobile_lod.glb" if OS.has_feature("mobile") else "res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend"
	if ResourceLoader.exists(castle_path):
		var castle_scene := load(castle_path) as PackedScene
		if castle_scene:
			var castle := castle_scene.instantiate()
			castle.position = Vector3(0, 8.0, -35)
			castle.scale = Vector3.ONE * 0.28
			_repair_cinematic_castle_materials(castle)
			scene.add_child(castle)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4.4, 9.5)
	camera.fov = 54
	scene.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0, 4.8, -30))
	camera.current = true
	var rain := GPUParticles3D.new()
	rain.name = "MenuRain"
	rain.amount = 150
	rain.lifetime = 2.8
	rain.visibility_aabb = AABB(Vector3(-32, -5, -45), Vector3(64, 32, 64))
	var rain_mesh := BoxMesh.new()
	rain_mesh.size = Vector3(0.018, 0.36, 0.018)
	var rain_material := StandardMaterial3D.new()
	rain_material.albedo_color = Color(0.35, 0.42, 0.52, 0.42)
	rain_mesh.material = rain_material
	rain.draw_pass_1 = rain_mesh
	var rain_process := ParticleProcessMaterial.new()
	rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_process.emission_box_extents = Vector3(28, 12, 28)
	rain_process.direction = Vector3(0.12, -1.0, 0.0)
	rain_process.initial_velocity_min = 6.0
	rain_process.initial_velocity_max = 9.0
	rain_process.gravity = Vector3(0, -2.0, 0)
	rain_process.scale_min = 0.6
	rain_process.scale_max = 1.0
	rain.process_material = rain_process
	rain.position = Vector3(0, 11, -12)
	rain.emitting = true
	scene.add_child(rain)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-32, -25, 0)
	moon.light_color = Color(0.47, 0.56, 0.75)
	moon.light_energy = 0.78
	scene.add_child(moon)
	var lightning := DirectionalLight3D.new()
	lightning.name = "DistantLightning"
	lightning.rotation_degrees = Vector3(-72, 18, 0)
	lightning.light_color = Color(0.66, 0.75, 0.95)
	lightning.light_energy = 0.0
	lightning.shadow_enabled = false
	scene.add_child(lightning)
	var lightning_timer := Timer.new()
	lightning_timer.name = "RareLightning"
	lightning_timer.one_shot = true
	lightning_timer.autostart = true
	lightning_timer.timeout.connect(func():
		var flicker := create_tween()
		flicker.tween_property(lightning, "light_energy", 0.8, 0.09)
		flicker.tween_property(lightning, "light_energy", 0.0, 0.38)
		lightning_timer.start(randf_range(23.0, 43.0))
	)
	scene.add_child(lightning_timer)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-3.5, 2.8, -11)
	lamp.light_color = Color(1.0, 0.58, 0.29)
	lamp.light_energy = 1.3
	lamp.omni_range = 8
	scene.add_child(lamp)
	var castle_fill := OmniLight3D.new()
	castle_fill.name = "CastleMoonFill"
	castle_fill.position = Vector3(0, 8, -28)
	castle_fill.light_color = Color(0.48, 0.56, 0.72)
	castle_fill.light_energy = 2.0
	castle_fill.omni_range = 34.0
	castle_fill.shadow_enabled = false
	scene.add_child(castle_fill)
	var display := SubViewportContainer.new()
	display.stretch = true
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.add_child(world)
	add_child(display)
	_background = TextureRect.new()
	_background.texture = world.get_texture()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	var shade := ColorRect.new()
	shade.color = Color(0.006, 0.008, 0.014, 0.52)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _repair_cinematic_castle_materials(root: Node) -> void:
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh:
			var source_material: Material = child.get_active_material(0) if child.mesh.get_surface_count() > 0 else null
			if source_material is StandardMaterial3D:
				var material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
				material.albedo_color = Color(0.78, 0.8, 0.85, 1.0)
				material.roughness = 0.92
				material.metallic = 0.0
				child.material_override = material
		_repair_cinematic_castle_materials(child)

func _build_menu() -> void:
	var content := HBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 46
	content.offset_top = 28
	content.offset_right = -46
	content.offset_bottom = -32
	content.add_theme_constant_override("separation", 36)
	add_child(content)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = minf(390.0, get_viewport_rect().size.x * 0.86)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	content.add_child(col)
	_logo = TextureRect.new()
	_logo.texture = load("res://ui/art/the_last_vow_logo.png")
	_logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(col.custom_minimum_size.x, 180)
	col.add_child(_logo)
	var tagline := _label("Some promises survive even death.", 17, Color(0.78, 0.73, 0.64))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tagline)
	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 7)
	col.add_child(_panel)
	_status = _label("A GAME BY SHUBHAM SINGH", 12, Color(0.62, 0.59, 0.53))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_status)
	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(spacer2)
	_show_main()

func _label(text: String, size: int, color: Color) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	return item

func _button(text: String, callback: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(minf(340.0, get_viewport_rect().size.x * 0.84), 43)
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.84, 0.8, 0.7))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.57))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.05, 0.07, 0.84)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.15, 0.13, 0.1, 0.94)))
	button.pressed.connect(callback)
	return button

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.45, 0.39, 0.27, 0.78)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 14
	style.content_margin_right = 14
	return style

func _clear() -> void:
	for child in _panel.get_children(): child.queue_free()

func _show_main() -> void:
	_clear()
	_logo.custom_minimum_size = Vector2((_panel.get_parent() as Control).custom_minimum_size.x, 180)
	_panel.add_child(_button("START GAME", _start_pressed))
	_panel.add_child(_button("CONTINUE", _continue_game, not SaveManager.has_valid_save()))
	_panel.add_child(_button("CHAPTER SELECT", _show_chapters))
	_panel.add_child(_button("SETTINGS", _show_settings))
	_panel.add_child(_button("CREDITS", _show_credits))
	_panel.add_child(_button("EXIT GAME", _exit_game))

func _start_pressed() -> void:
	if SaveManager.has_valid_save():
		_show_confirmation()
	else:
		_start_new_game()

func _show_confirmation() -> void:
	_clear()
	_panel.add_child(_label("Start a new story? Existing progress will be kept until you confirm.", 15, Color(0.88, 0.83, 0.72)))
	_panel.add_child(_button("BEGIN NEW GAME — OVERWRITE SAVE", _start_new_game))
	_panel.add_child(_button("KEEP MY SAVE", _show_main))

func _start_new_game() -> void:
	if _busy: return
	_busy = true
	GameManager.start_new_game()
	AudioManager.stop_ambience_layer("wind", 0.7)
	AudioManager.stop_ambience_layer("heavy_rain", 0.7)
	AudioManager.stop_ambience_layer("suspense", 0.7)
	SceneManager.change_to_threaded(INTRO)

func _continue_game() -> void:
	if _busy or not SaveManager.has_valid_save(): return
	var saved := SaveManager.load_game()
	if saved.is_empty():
		_status.text = "Save could not be loaded. Your file has been left untouched."
		return
	_busy = true
	SceneManager.change_to_threaded(SaveManager._scene_for_chapter(GameManager.current_chapter))

func _show_chapters() -> void:
	_clear()
	var saved_unlocks := SaveManager.get_saved_unlocked_chapters()
	for entry in CHAPTERS:
		var chapter_id: String = entry[1]
		var exists := ResourceLoader.exists("res://scenes/chapters/%s/%s.tscn" % [chapter_id, chapter_id])
		var content_ready := chapter_id == "chapter_01"
		var unlocked := GameManager.unlocked_chapters.has(chapter_id) or saved_unlocks.has(chapter_id) or chapter_id == "chapter_01"
		var text := str(entry[0]) + ("" if exists and unlocked and content_ready else "  ·  UNAVAILABLE")
		_panel.add_child(_button(text, func(): _launch_chapter(chapter_id), not exists or not unlocked or not content_ready))
	_panel.add_child(_button("BACK", _show_main))

func _launch_chapter(chapter_id: String) -> void:
	if _busy: return
	_busy = true
	GameManager.session_started = true
	GameManager.set_chapter(chapter_id)
	SceneManager.change_to_threaded("res://scenes/chapters/%s/%s.tscn" % [chapter_id, chapter_id])

func _show_settings() -> void:
	_clear()
	_logo.custom_minimum_size = Vector2((_panel.get_parent() as Control).custom_minimum_size.x, 130)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(370, 260)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(scroll)
	var settings_rows := VBoxContainer.new()
	settings_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_rows.add_theme_constant_override("separation", 5)
	scroll.add_child(settings_rows)
	var preset := OptionButton.new()
	for choice in ["Low", "Medium", "High"]: preset.add_item(choice)
	preset.selected = ["low", "medium", "high"].find(str(SettingsManager.get_graphics_preset()))
	preset.item_selected.connect(func(index): SettingsManager.set_graphics_preset([&"low", &"medium", &"high"][index]))
	settings_rows.add_child(_label("GRAPHICS QUALITY", 14, Color(0.78,0.73,0.64)))
	settings_rows.add_child(preset)
	var fullscreen := CheckButton.new()
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = bool(SettingsManager.get_all_settings().get("fullscreen", false))
	fullscreen.toggled.connect(SettingsManager.set_fullscreen)
	settings_rows.add_child(fullscreen)
	for bus in ["Master", "Music", "Ambience", "SFX", "Voice", "UI"]:
		var row := HBoxContainer.new()
		row.add_child(_label(bus, 13, Color(0.77, 0.74, 0.68)))
		var slider := HSlider.new()
		slider.min_value = 0.0; slider.max_value = 1.0; slider.step = 0.01; slider.value = float(SettingsManager.get_all_settings()[bus.to_lower()]); slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(value): SettingsManager.set_bus_volume(bus, value); SettingsManager.save_settings())
		row.add_child(slider); settings_rows.add_child(row)
	_add_setting_slider(settings_rows, "Mouse sensitivity", "mouse_sensitivity", 0.001, 0.006, 0.0001)
	settings_rows.add_child(_label("TOUCH CONTROLS", 15, Color(0.84, 0.75, 0.58)))
	settings_rows.add_child(_label("Adjust all button sizes here. In game: Pause > Touch Control Settings > Edit Layout, then drag each icon.", 11, Color(0.68, 0.68, 0.66)))
	_add_setting_slider(settings_rows, "Look sensitivity", "touch_sensitivity", 0.5, 2.0, 0.05)
	_add_setting_slider(settings_rows, "Touch joystick size", "touch_joystick_size", 0.8, 1.35, 0.05)
	_add_setting_slider(settings_rows, "All action button sizes", "touch_button_size", 0.8, 1.35, 0.05)
	_add_setting_slider(settings_rows, "Button and joystick opacity", "touch_control_opacity", 0.3, 0.9, 0.05)
	_add_setting_slider(settings_rows, "Joystick dead zone", "touch_deadzone", 0.05, 0.3, 0.01)
	var invert_touch := CheckButton.new()
	invert_touch.text = "Invert vertical touch look"
	invert_touch.button_pressed = bool(SettingsManager.get_all_settings().get("invert_camera", false))
	invert_touch.toggled.connect(func(value: bool) -> void: SettingsManager.set_preference("invert_camera", value))
	settings_rows.add_child(invert_touch)
	var sprint_toggle := CheckButton.new()
	sprint_toggle.text = "Sprint toggle (off = hold)"
	sprint_toggle.button_pressed = bool(SettingsManager.get_all_settings().get("sprint_toggle", false))
	sprint_toggle.toggled.connect(func(value: bool) -> void: SettingsManager.set_preference("sprint_toggle", value))
	settings_rows.add_child(sprint_toggle)
	settings_rows.add_child(_label("CROUCH INPUT", 12, Color(0.77, 0.74, 0.68)))
	var crouch_mode := OptionButton.new()
	crouch_mode.add_item("Toggle")
	crouch_mode.add_item("Hold")
	crouch_mode.selected = 1 if str(SettingsManager.get_all_settings().get("crouch_mode", "toggle")) == "hold" else 0
	crouch_mode.item_selected.connect(func(index: int) -> void: SettingsManager.set_preference("crouch_mode", "hold" if index == 1 else "toggle"))
	settings_rows.add_child(crouch_mode)
	settings_rows.add_child(_button("RESTORE TOUCH CONTROL DEFAULTS", _reset_touch_controls))
	if not OS.has_feature("mobile"):
		var preview := CheckButton.new()
		preview.text = "Developer: show mobile HUD on desktop"
		preview.button_pressed = bool(SettingsManager.get_all_settings().get("mobile_control_preview", false))
		preview.toggled.connect(func(value: bool) -> void: SettingsManager.set_preference("mobile_control_preview", value))
		settings_rows.add_child(preview)
	settings_rows.add_child(_label("LEFT THUMB: MOVE   ·   RIGHT THUMB: LOOK", 11, Color(0.77, 0.74, 0.68)))
	_add_setting_option(settings_rows, "FPS limit", "fps_limit", [30, 60, 90, 120])
	_add_setting_slider(settings_rows, "Render scale", "render_scale", 0.65, 1.0, 0.05)
	_add_setting_slider(settings_rows, "Subtitle size", "subtitle_size", 18, 34, 1)
	for setting in ["subtitles", "reduced_camera_shake"]:
		var toggle := CheckButton.new()
		toggle.text = {"invert_camera":"Invert camera", "subtitles":"Subtitles", "reduced_camera_shake":"Reduced camera shake"}[setting]
		toggle.button_pressed = bool(SettingsManager.get_all_settings().get(setting, false))
		toggle.toggled.connect(func(value): SettingsManager.set_preference(setting, value))
		settings_rows.add_child(toggle)
	settings_rows.add_child(_label("HORROR ACCESSIBILITY", 14, Color(0.84, 0.75, 0.58)))
	var horror_level := OptionButton.new()
	for choice in ["Low", "Standard", "High"]: horror_level.add_item(choice)
	var horror_names := ["low", "standard", "high"]
	horror_level.selected = maxi(0, horror_names.find(str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))))
	horror_level.item_selected.connect(func(index): SettingsManager.set_preference("horror_intensity", horror_names[index]))
	settings_rows.add_child(horror_level)
	_add_setting_slider(settings_rows, "Jumpscare audio level", "jumpscare_volume", 0.0, 1.0, 0.05)
	var reduce_flash := CheckButton.new()
	reduce_flash.text = "Reduced flashes"
	reduce_flash.button_pressed = bool(SettingsManager.get_all_settings().get("reduced_flashing", false))
	reduce_flash.toggled.connect(func(value: bool): SettingsManager.set_preference("reduced_flashing", value))
	settings_rows.add_child(reduce_flash)
	if OS.has_feature("editor"):
		var horror_debug := CheckButton.new()
		horror_debug.text = "Developer: forest horror debug"
		horror_debug.button_pressed = bool(SettingsManager.get_all_settings().get("horror_debug_mode", false))
		horror_debug.toggled.connect(func(value: bool): SettingsManager.set_preference("horror_debug_mode", value))
		settings_rows.add_child(horror_debug)
	_panel.add_child(_button("BACK", _show_main))
	_panel.add_child(_button("RESET TO DEFAULTS", _reset_settings))

func _add_setting_slider(parent: Control, label_text: String, key: String, minimum: float, maximum: float, step: float) -> void:
	var row := HBoxContainer.new()
	row.add_child(_label(label_text, 12, Color(0.77, 0.74, 0.68)))
	var slider := HSlider.new()
	slider.min_value = minimum; slider.max_value = maximum; slider.step = step
	slider.value = float(SettingsManager.get_all_settings().get(key, minimum))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value): SettingsManager.set_preference(key, value))
	row.add_child(slider)
	parent.add_child(row)

func _add_setting_option(parent: Control, label_text: String, key: String, options: Array) -> void:
	var row := HBoxContainer.new()
	row.add_child(_label(label_text, 12, Color(0.77, 0.74, 0.68)))
	var option := OptionButton.new()
	for value in options: option.add_item(str(value))
	option.selected = maxi(0, options.find(int(SettingsManager.get_all_settings().get(key, 60))))
	option.item_selected.connect(func(index): SettingsManager.set_preference(key, options[index]))
	row.add_child(option)
	parent.add_child(row)

func _reset_settings() -> void:
	SettingsManager.apply_settings({"master":1.0,"music":1.0,"ambience":1.0,"sfx":1.0,"voice":1.0,"ui":1.0,"fullscreen":false,"graphics_quality":"medium","fps_limit":60,"render_scale":1.0,"mouse_sensitivity":0.0022,"touch_sensitivity":1.0,"touch_joystick_size":1.0,"touch_button_size":1.0,"touch_control_opacity":0.64,"touch_deadzone":0.14,"touch_layout_positions":{},"touch_layout_edit_mode":false,"sprint_toggle":false,"crouch_mode":"toggle","mobile_control_preview":false,"invert_camera":false,"subtitles":true,"subtitle_size":25,"reduced_camera_shake":false,"horror_intensity":"standard","jumpscare_volume":0.75,"reduced_flashing":false,"horror_debug_mode":false})
	SettingsManager.save_settings()
	_show_settings()

func _reset_touch_controls() -> void:
	SettingsManager.apply_settings({"touch_sensitivity":1.0,"touch_joystick_size":1.0,"touch_button_size":1.0,"touch_control_opacity":0.64,"touch_deadzone":0.14,"touch_layout_positions":{},"touch_layout_edit_mode":false,"invert_camera":false,"sprint_toggle":false,"crouch_mode":"toggle"})
	SettingsManager.save_settings()
	_show_settings()

func _show_credits() -> void:
	_clear()
	_panel.add_child(_label("THE LAST VOW\n\nCreated, written, produced and directed by\nShubham Singh\n\nThird-party asset and audio acknowledgements\nare listed with the included source assets.", 16, Color(0.83,0.79,0.7)))
	_panel.add_child(_button("BACK", _show_main))

func _exit_game() -> void:
	get_tree().quit()
