extends Control

var _timer := 0.0
var _label: Label
var _fade: ColorRect
var _leaving := false

func _ready() -> void:
	AudioManager.play_sfx("suspense", "UI")
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label = Label.new()
	_label.text = "AN INDEPENDENT GAME PRODUCTION\n\nSHUBHAM SINGH\n\nP R E S E N T S"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 27)
	_label.add_theme_color_override("font_color", Color(0.78, 0.73, 0.62))
	_label.modulate.a = 0.0
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_label.position = Vector2(-350, -120)
	_label.size = Vector2(700, 240)
	add_child(_label)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.8)
	create_tween().tween_property(_label, "modulate:a", 1.0, 1.2).set_delay(0.45)

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= 3.6 and not _leaving:
		_go_to_menu()

func _unhandled_input(event: InputEvent) -> void:
	if _timer >= 1.0 and (event.is_action_pressed("ui_accept") or event is InputEventScreenTouch and event.pressed):
		_go_to_menu()

func _go_to_menu() -> void:
	if _leaving: return
	_leaving = true
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.45)
	tween.tween_callback(func(): SceneManager.change_to("res://scenes/ui/MainMenu.tscn"))
