extends Control
## Lightweight pause overlay shared by keyboard Escape and Android pause button.

signal pause_toggled(is_paused: bool)

var _is_paused := false
var _player: FirstPersonPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_menu()

func set_player(player: FirstPersonPlayer) -> void:
	_player = player

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	_is_paused = not _is_paused
	visible = _is_paused
	pause_toggled.emit(_is_paused)

func _build_menu() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.008, 0.012, 0.02, 0.84)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 235)
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 18)
	panel.add_child(stack)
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
	var quit := Button.new()
	quit.text = "QUIT TO DESKTOP"
	quit.pressed.connect(func() -> void: get_tree().quit())
	stack.add_child(quit)
