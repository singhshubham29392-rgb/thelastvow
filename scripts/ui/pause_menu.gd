extends Control
## Lightweight pause overlay shared by keyboard Escape and Android pause button.

signal pause_toggled(is_paused: bool)

var _is_paused := false
var _player: FirstPersonPlayer
var _stack: VBoxContainer
var _center_container: CenterContainer
var _settings_open := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	SettingsManager.preference_changed.connect(_on_preference_changed)
	_build_menu()

func set_player(player: FirstPersonPlayer) -> void:
	_player = player

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	_is_paused = not _is_paused
	visible = _is_paused
	pause_toggled.emit(_is_paused)

func _build_menu() -> void:
	_settings_open = false
	if _stack != null and bool(SettingsManager.get_all_settings().get("touch_layout_edit_mode", false)):
		SettingsManager.set_preference("touch_layout_edit_mode", false)
	if _stack == null:
		var veil := ColorRect.new()
		veil.color = Color(0.008, 0.012, 0.02, 0.84)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(veil)
		_center_container = CenterContainer.new()
		_center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_center_container)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(360, 340)
		_center_container.add_child(panel)
		_stack = VBoxContainer.new()
		_stack.alignment = BoxContainer.ALIGNMENT_CENTER
		_stack.add_theme_constant_override("separation", 14)
		panel.add_child(_stack)
	if _center_container:
		_center_container.offset_top = 0.0
		_center_container.offset_bottom = 0.0
	_clear_stack()
	var stack := _stack
	var title := Label.new()
	title.text = "THE LAST VOW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	stack.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "THE FORGOTTEN ROAD"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	stack.add_child(subtitle)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.pressed.connect(toggle_pause)
	stack.add_child(resume)
	var settings := Button.new()
	settings.text = "TOUCH CONTROL SETTINGS"
	settings.pressed.connect(_show_touch_settings)
	stack.add_child(settings)
	var horror_settings := Button.new()
	horror_settings.text = "HORROR ACCESSIBILITY"
	horror_settings.pressed.connect(_show_horror_settings)
	stack.add_child(horror_settings)
	var quality := Button.new()
	quality.text = "QUALITY: %s" % str(SettingsManager.get_graphics_preset()).to_upper()
	quality.pressed.connect(func() -> void:
		quality.text = "QUALITY: %s" % str(SettingsManager.cycle_graphics_preset()).to_upper()
	)
	stack.add_child(quality)
	var quit := Button.new()
	quit.text = "QUIT TO DESKTOP"
	quit.pressed.connect(func() -> void: get_tree().quit())
	stack.add_child(quit)

func _show_touch_settings() -> void:
	_settings_open = true
	_clear_stack()
	var heading := Label.new()
	heading.text = "TOUCH CONTROLS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 21)
	_stack.add_child(heading)
	var help := Label.new()
	help.text = "Changes save automatically. Enable Edit Layout, drag each icon, then tap DONE at the top."
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(help)
	_add_touch_slider("Look sensitivity", "touch_sensitivity", 0.5, 2.0, 0.05)
	_add_touch_slider("Joystick size", "touch_joystick_size", 0.8, 1.35, 0.05)
	_add_touch_slider("All action button sizes", "touch_button_size", 0.8, 1.35, 0.05)
	_add_touch_slider("Button opacity", "touch_control_opacity", 0.3, 0.9, 0.05)
	_add_touch_slider("Joystick dead zone", "touch_deadzone", 0.05, 0.3, 0.01)
	var edit_layout := CheckButton.new()
	edit_layout.text = "Edit layout (drag joystick/buttons)"
	edit_layout.button_pressed = bool(SettingsManager.get_all_settings().get("touch_layout_edit_mode", false))
	edit_layout.toggled.connect(func(value: bool) -> void: SettingsManager.set_preference("touch_layout_edit_mode", value))
	_stack.add_child(edit_layout)
	var invert := CheckButton.new()
	invert.text = "Invert vertical look"
	invert.button_pressed = bool(SettingsManager.get_all_settings().get("invert_camera", false))
	invert.toggled.connect(func(value: bool) -> void: SettingsManager.set_preference("invert_camera", value))
	_stack.add_child(invert)
	var sprint := CheckButton.new()
	sprint.text = "Sprint toggle (off = hold)"
	sprint.button_pressed = bool(SettingsManager.get_all_settings().get("sprint_toggle", false))
	sprint.toggled.connect(func(value: bool) -> void: SettingsManager.set_preference("sprint_toggle", value))
	_stack.add_child(sprint)
	var crouch := OptionButton.new()
	crouch.add_item("Crouch: Toggle")
	crouch.add_item("Crouch: Hold")
	crouch.selected = 1 if str(SettingsManager.get_all_settings().get("crouch_mode", "toggle")) == "hold" else 0
	crouch.item_selected.connect(func(index: int) -> void: SettingsManager.set_preference("crouch_mode", "hold" if index == 1 else "toggle"))
	_stack.add_child(crouch)
	var reset := Button.new()
	reset.text = "RESTORE TOUCH DEFAULTS"
	reset.pressed.connect(_reset_touch_settings)
	_stack.add_child(reset)
	var back := Button.new()
	back.text = "BACK TO PAUSE MENU"
	back.pressed.connect(_build_menu)
	_stack.add_child(back)

func _show_horror_settings() -> void:
	_settings_open = true
	_clear_stack()
	var heading := Label.new()
	heading.text = "HORROR ACCESSIBILITY"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 20)
	_stack.add_child(heading)
	var level := OptionButton.new()
	for option in ["Low", "Standard", "High"]: level.add_item(option)
	var names := ["low", "standard", "high"]
	level.selected = maxi(0, names.find(str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))))
	level.item_selected.connect(func(index: int): SettingsManager.set_preference("horror_intensity", names[index]))
	_stack.add_child(level)
	var volume_row := HBoxContainer.new()
	var volume_label := Label.new()
	volume_label.text = "Jumpscare audio"
	volume_row.add_child(volume_label)
	var volume := HSlider.new()
	volume.min_value = 0.0; volume.max_value = 1.0; volume.step = 0.05
	volume.value = float(SettingsManager.get_all_settings().get("jumpscare_volume", 0.75))
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.value_changed.connect(func(value: float): SettingsManager.set_preference("jumpscare_volume", value))
	volume_row.add_child(volume)
	_stack.add_child(volume_row)
	var reduce_flash := CheckButton.new()
	reduce_flash.text = "Reduced flashes"
	reduce_flash.button_pressed = bool(SettingsManager.get_all_settings().get("reduced_flashing", false))
	reduce_flash.toggled.connect(func(value: bool): SettingsManager.set_preference("reduced_flashing", value))
	_stack.add_child(reduce_flash)
	var back := Button.new()
	back.text = "BACK TO PAUSE MENU"
	back.pressed.connect(_build_menu)
	_stack.add_child(back)

func _add_touch_slider(label_text: String, key: String, minimum: float, maximum: float, step: float) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 150
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = float(SettingsManager.get_all_settings().get(key, minimum))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float) -> void: SettingsManager.set_preference(key, value))
	row.add_child(slider)
	_stack.add_child(row)

func _reset_touch_settings() -> void:
	SettingsManager.apply_settings({"touch_sensitivity":1.0,"touch_joystick_size":1.0,"touch_button_size":1.0,"touch_control_opacity":0.64,"touch_deadzone":0.14,"touch_layout_positions":{},"touch_layout_edit_mode":false,"invert_camera":false,"sprint_toggle":false,"crouch_mode":"toggle"})
	SettingsManager.save_settings()
	_show_touch_settings()

func _clear_stack() -> void:
	for child in _stack.get_children():
		_stack.remove_child(child)
		child.queue_free()

func _on_preference_changed(key: String, value: Variant) -> void:
	if key == "touch_layout_edit_mode" and _center_container:
		_center_container.offset_top = 82.0 if bool(value) else 0.0
		_center_container.offset_bottom = 0.0
