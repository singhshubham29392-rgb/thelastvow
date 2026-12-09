extends Control

var _status: Label
var _bar: ProgressBar
var _elapsed := 0.0

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.005, 0.007, 0.012)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var logo := TextureRect.new()
	logo.texture = load("res://ui/art/the_last_vow_logo.png")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	logo.position = Vector2(-220, -160)
	logo.size = Vector2(440, 210)
	add_child(logo)
	_status = Label.new()
	_status.text = "LOADING"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_status.position = Vector2(-200, 80)
	_status.size = Vector2(400, 32)
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", Color(0.75, 0.71, 0.63))
	add_child(_status)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bar.position = Vector2(-170, 124)
	_bar.size = Vector2(340, 5)
	add_child(_bar)
	_load_target()

func _load_target() -> void:
	var path := SceneManager.pending_threaded_path
	if path.is_empty():
		SceneManager.change_to("res://scenes/ui/MainMenu.tscn")
		return
	var progress: Array = [0.0]
	var status := ResourceLoader.load_threaded_get_status(path, progress)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_bar.value = float(progress[0]) * 100.0
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path, progress)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		push_error("Threaded loading failed for: " + path)
		SceneManager.pending_threaded_path = ""
		SceneManager.change_to("res://scenes/ui/MainMenu.tscn")
		return
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	SceneManager.pending_threaded_path = ""
	if packed == null:
		push_error("Threaded resource was not a PackedScene: " + path)
		SceneManager.change_to("res://scenes/ui/MainMenu.tscn")
		return
	_bar.value = 100.0
	get_tree().change_scene_to_packed(packed)
