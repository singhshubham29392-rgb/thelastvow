extends Control
class_name MobileTouchControls
## Id-tracked virtual joystick, camera look surface and compact action pads.

signal movement_changed(value: Vector2)
signal camera_dragged(relative: Vector2)
signal action_pressed(action: StringName)
signal action_released(action: StringName)

const MOUSE_TOUCH_ID := -1

var _active := false
var _interaction_available := false
var _look_blocked := false
var _touches: Dictionary = {}
var _action_rects: Dictionary = {}
var _joystick_center := Vector2.ZERO
var _joystick_radius := 76.0
var _joystick_deadzone := 0.14
var _joystick_id := -99
var _look_id := -99
var _joystick_value := Vector2.ZERO
var _safe_rect := Rect2()
var _last_draw_signature := ""
var _previous_mouse_emulation := true
var _layout_edit_mode := false
var _layout_done_rect := Rect2()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_previous_mouse_emulation = Input.emulate_mouse_from_touch
	if not SettingsManager.preference_changed.is_connected(_on_preference_changed):
		SettingsManager.preference_changed.connect(_on_preference_changed)
	refresh_enabled()
	_refresh_layout()

func refresh_enabled() -> void:
	_active = OS.has_feature("mobile") or bool(SettingsManager.get_all_settings().get("mobile_control_preview", false))
	Input.emulate_mouse_from_touch = false if _active else _previous_mouse_emulation
	visible = _active
	if not _active:
		clear_active_inputs()
	queue_redraw()

func _on_preference_changed(key: String, _value: Variant) -> void:
	if key == "mobile_control_preview":
		refresh_enabled()
	elif key in ["touch_joystick_size", "touch_button_size", "touch_control_opacity", "touch_deadzone"]:
		_refresh_layout()
	elif key == "touch_layout_positions":
		_refresh_layout()
	elif key == "touch_layout_edit_mode":
		_layout_edit_mode = bool(_value)
		if _layout_edit_mode:
			_joystick_value = Vector2.ZERO
			movement_changed.emit(Vector2.ZERO)
		elif _player_is_paused():
			set_controls_visible(false)
		queue_redraw()

func set_interaction_available(available: bool) -> void:
	if _interaction_available == available:
		return
	_interaction_available = available
	queue_redraw()

func set_look_blocked(blocked: bool) -> void:
	_look_blocked = blocked
	if blocked and _look_id != -99:
		_release_touch(_look_id)

func clear_active_inputs() -> void:
	for touch_id in _touches.keys():
		_release_touch(int(touch_id))
	_touches.clear()
	_joystick_id = -99
	_look_id = -99
	_joystick_value = Vector2.ZERO
	movement_changed.emit(Vector2.ZERO)
	queue_redraw()

func set_controls_visible(show_controls: bool) -> void:
	if not _active:
		return
	if not show_controls:
		clear_active_inputs()
	visible = show_controls

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_refresh_layout()
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and not touch.canceled:
			_begin_touch(touch.index, touch.position)
		else:
			_release_touch(touch.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_update_touch(drag.index, drag.position)
		get_viewport().set_input_as_handled()
	elif not OS.has_feature("mobile") and bool(SettingsManager.get_all_settings().get("mobile_control_preview", false)):
		_handle_preview_mouse(event)

func _handle_preview_mouse(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			_begin_touch(MOUSE_TOUCH_ID, button.position)
		else:
			_release_touch(MOUSE_TOUCH_ID)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _touches.has(MOUSE_TOUCH_ID):
		_update_touch(MOUSE_TOUCH_ID, (event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()

func _begin_touch(touch_id: int, position: Vector2) -> void:
	if _touches.has(touch_id):
		return
	if _layout_edit_mode:
		if _layout_done_rect.has_point(position):
			SettingsManager.set_preference("touch_layout_edit_mode", false)
			return
		if position.distance_to(_joystick_center) <= _joystick_radius * 1.42:
			_touches[touch_id] = {"kind": "layout", "layout_id": "joystick"}
			return
		for action in _action_rects:
			if (_action_rects[action] as Rect2).has_point(position):
				_touches[touch_id] = {"kind": "layout", "layout_id": str(action)}
				return
		return
	if position.distance_to(_joystick_center) <= _joystick_radius * 1.42 and _joystick_id == -99:
		_joystick_id = touch_id
		_touches[touch_id] = {"kind": "joystick"}
		_update_joystick(position)
		queue_redraw()
		return
	for action in _action_rects:
		if not _is_action_available(action):
			continue
		if (_action_rects[action] as Rect2).has_point(position):
			_touches[touch_id] = {"kind": "action", "action": action}
			_press_action(action)
			return
	if not _look_blocked and _look_id == -99 and position.x >= _safe_rect.position.x + _safe_rect.size.x * 0.38:
		_look_id = touch_id
		_touches[touch_id] = {"kind": "look", "last": position}

func _update_touch(touch_id: int, position: Vector2) -> void:
	if not _touches.has(touch_id):
		return
	var touch: Dictionary = _touches[touch_id]
	match str(touch.get("kind", "")):
		"joystick":
			_update_joystick(position)
		"look":
			var previous: Vector2 = touch.get("last", position)
			var relative := position - previous
			touch["last"] = position
			_touches[touch_id] = touch
			if not _look_blocked:
				camera_dragged.emit(relative)
		"layout":
			_move_layout_control(str(touch.get("layout_id", "")), position, false)

func _release_touch(touch_id: int) -> void:
	if not _touches.has(touch_id):
		return
	var touch: Dictionary = _touches[touch_id]
	match str(touch.get("kind", "")):
		"joystick":
			_joystick_id = -99
			_joystick_value = Vector2.ZERO
			movement_changed.emit(Vector2.ZERO)
			queue_redraw()
		"look":
			if _look_id == touch_id:
				_look_id = -99
		"action":
			_release_action(StringName(touch.get("action", "")))
		"layout":
			var layout_id := str(touch.get("layout_id", ""))
			var control_center := _joystick_center if layout_id == "joystick" else (_action_rects[StringName(layout_id)] as Rect2).get_center()
			_settings_store_layout(layout_id, control_center, true)
	_touches.erase(touch_id)

func _update_joystick(position: Vector2) -> void:
	var offset := position - _joystick_center
	var distance := offset.length()
	var normalized := offset / maxf(_joystick_radius, 1.0)
	if distance > _joystick_radius:
		normalized = normalized.normalized()
	var strength := normalized.length()
	if strength < _joystick_deadzone:
		normalized = Vector2.ZERO
	else:
		normalized = normalized.normalized() * inverse_lerp(_joystick_deadzone, 1.0, strength)
	_joystick_value = normalized
	movement_changed.emit(normalized)
	queue_redraw()

func _press_action(action: StringName) -> void:
	action_pressed.emit(action)

func _release_action(action: StringName) -> void:
	action_released.emit(action)

func _refresh_layout() -> void:
	var viewport_rect := get_viewport_rect()
	_safe_rect = viewport_rect
	var display_safe := DisplayServer.get_display_safe_area()
	if display_safe.size.x > 0 and display_safe.size.y > 0:
		var window_position := DisplayServer.window_get_position()
		var adjusted := Rect2(display_safe.position - window_position, display_safe.size).intersection(viewport_rect)
		if adjusted.size.x > 0 and adjusted.size.y > 0:
			_safe_rect = adjusted
	var settings := SettingsManager.get_all_settings()
	var base_scale := clampf(minf(viewport_rect.size.y / 720.0, viewport_rect.size.x / 1280.0), 0.72, 1.35)
	var joystick_scale := base_scale * float(settings.get("touch_joystick_size", 1.0))
	var button_scale := base_scale * float(settings.get("touch_button_size", 1.0))
	_joystick_radius = 76.0 * joystick_scale
	_joystick_deadzone = clampf(float(settings.get("touch_deadzone", 0.14)), 0.04, 0.4)
	var margin := 24.0 * base_scale
	_layout_done_rect = Rect2(Vector2(_safe_rect.position.x + (_safe_rect.size.x - 144.0 * base_scale) * 0.5, _safe_rect.position.y + 48.0 * base_scale), Vector2(144.0, 40.0) * base_scale)
	var joystick_default := Vector2(_safe_rect.position.x + _joystick_radius + margin, _safe_rect.end.y - _joystick_radius - margin)
	_joystick_center = _layout_center("joystick", joystick_default, _joystick_radius)
	var button_radius := 31.0 * button_scale
	var right_x := _safe_rect.end.x - button_radius - margin
	var left_x := right_x - (button_radius * 2.0 + 14.0 * base_scale)
	var bottom_y := _safe_rect.end.y - button_radius - margin
	var row_gap := button_radius * 2.0 + 12.0 * base_scale
	_action_rects.clear()
	_action_rects[&"interact"] = _layout_rect("interact", Vector2(right_x, bottom_y), button_radius)
	_action_rects[&"inventory"] = _layout_rect("inventory", Vector2(left_x, bottom_y), button_radius)
	_action_rects[&"medical"] = _layout_rect("medical", Vector2(right_x, bottom_y - row_gap), button_radius)
	_action_rects[&"flashlight"] = _layout_rect("flashlight", Vector2(left_x, bottom_y - row_gap), button_radius)
	_action_rects[&"sprint"] = _layout_rect("sprint", Vector2(right_x, bottom_y - row_gap * 2.0), button_radius)
	_action_rects[&"crouch"] = _layout_rect("crouch", Vector2(left_x, bottom_y - row_gap * 2.0), button_radius)
	_action_rects[&"pause"] = _layout_rect("pause", Vector2(_safe_rect.end.x - button_radius - margin, _safe_rect.position.y + button_radius + margin), button_radius)
	_last_draw_signature = "%s_%s_%s_%s" % [str(viewport_rect.size), str(_joystick_radius), str(button_radius), str(settings.get("touch_control_opacity", 0.64))]
	queue_redraw()

func _circle_rect(center: Vector2, radius: float) -> Rect2:
	return Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)

func _draw() -> void:
	if not _active:
		return
	var settings := SettingsManager.get_all_settings()
	var opacity := clampf(float(settings.get("touch_control_opacity", 0.64)), 0.25, 0.9)
	var base_color := Color(0.025, 0.034, 0.045, opacity * 0.62)
	var border_color := Color(0.75, 0.69, 0.55, opacity)
	if _layout_edit_mode:
		border_color = Color(0.54, 0.88, 0.72, minf(opacity + 0.18, 1.0))
	draw_circle(_joystick_center, _joystick_radius, base_color)
	draw_arc(_joystick_center, _joystick_radius, 0, TAU, 48, border_color, 2.0)
	var knob_center := _joystick_center + _joystick_value * _joystick_radius * 0.7
	draw_circle(knob_center, _joystick_radius * 0.38, Color(0.28, 0.27, 0.23, opacity * 0.72))
	draw_arc(knob_center, _joystick_radius * 0.38, 0, TAU, 32, border_color, 1.5)
	if _layout_edit_mode:
		draw_string(ThemeDB.fallback_font, _joystick_center + Vector2(-17, _joystick_radius * 0.84), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, border_color)
	for action in _action_rects:
		if not _is_action_available(action) and not _layout_edit_mode:
			continue
		var rect: Rect2 = _action_rects[action]
		var center := rect.get_center()
		var radius := rect.size.x * 0.5
		var pressed := _is_action_held(action)
		draw_circle(center, radius, Color(0.24, 0.19, 0.13, opacity * (0.78 if pressed else 0.55)))
		draw_arc(center, radius, 0, TAU, 36, border_color, 2.0)
		_draw_action_icon(action, center, radius * 0.9, Color(0.91, 0.87, 0.78, opacity))
		if _layout_edit_mode:
			draw_string(ThemeDB.fallback_font, center + Vector2(-36, radius * 0.78), str(action).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 72, 8, border_color)
	if _layout_edit_mode:
		draw_rect(_layout_done_rect, Color(0.035, 0.055, 0.05, 0.94), true)
		draw_rect(_layout_done_rect, border_color, false, 2.0)
		draw_string(ThemeDB.fallback_font, _layout_done_rect.position + Vector2(0, _layout_done_rect.size.y * 0.69), "DONE", HORIZONTAL_ALIGNMENT_CENTER, _layout_done_rect.size.x, 17, border_color)

func _draw_action_icon(action: StringName, center: Vector2, size: float, color: Color) -> void:
	var width := maxf(2.0, size * 0.085)
	match action:
		&"pause":
			draw_rect(Rect2(center + Vector2(-size * 0.28, -size * 0.42), Vector2(size * 0.18, size * 0.84)), color)
			draw_rect(Rect2(center + Vector2(size * 0.1, -size * 0.42), Vector2(size * 0.18, size * 0.84)), color)
		&"interact":
			draw_arc(center, size * 0.34, 0, TAU, 28, color, width)
			draw_line(center + Vector2(-size * 0.62, 0), center + Vector2(-size * 0.38, 0), color, width)
			draw_line(center + Vector2(size * 0.38, 0), center + Vector2(size * 0.62, 0), color, width)
			draw_line(center + Vector2(0, -size * 0.62), center + Vector2(0, -size * 0.38), color, width)
			draw_line(center + Vector2(0, size * 0.38), center + Vector2(0, size * 0.62), color, width)
		&"flashlight":
			draw_line(center + Vector2(-size * 0.2, size * 0.25), center + Vector2(size * 0.2, -size * 0.25), color, width * 2.0)
			draw_line(center + Vector2(-size * 0.35, size * 0.1), center + Vector2(-size * 0.05, size * 0.4), color, width * 2.0)
			draw_line(center + Vector2(size * 0.28, -size * 0.2), center + Vector2(size * 0.56, -size * 0.48), color, width)
			draw_line(center + Vector2(size * 0.38, -size * 0.05), center + Vector2(size * 0.7, -size * 0.05), color, width)
			draw_line(center + Vector2(size * 0.28, size * 0.1), center + Vector2(size * 0.56, size * 0.38), color, width)
		&"medical":
			draw_rect(Rect2(center + Vector2(-size * 0.48, -size * 0.32), Vector2(size * 0.96, size * 0.68)), color, false, width)
			draw_arc(center + Vector2(0, -size * 0.32), size * 0.2, PI, TAU, 16, color, width)
			draw_line(center + Vector2(0, -size * 0.16), center + Vector2(0, size * 0.18), color, width * 1.5)
			draw_line(center + Vector2(-size * 0.17, size * 0.01), center + Vector2(size * 0.17, size * 0.01), color, width * 1.5)
		&"inventory":
			draw_rect(Rect2(center + Vector2(-size * 0.42, -size * 0.24), Vector2(size * 0.84, size * 0.68)), color, false, width)
			draw_arc(center + Vector2(0, -size * 0.25), size * 0.22, PI, TAU, 16, color, width)
			draw_line(center + Vector2(-size * 0.42, size * 0.02), center + Vector2(size * 0.42, size * 0.02), color, width)
		&"sprint":
			draw_circle(center + Vector2(size * 0.1, -size * 0.39), size * 0.12, color)
			draw_line(center + Vector2(0, -size * 0.2), center + Vector2(-size * 0.12, size * 0.15), color, width * 1.5)
			draw_line(center + Vector2(-size * 0.06, -size * 0.02), center + Vector2(-size * 0.38, size * 0.02), color, width * 1.3)
			draw_line(center + Vector2(-size * 0.05, 0), center + Vector2(size * 0.34, -size * 0.12), color, width * 1.3)
			draw_line(center + Vector2(-size * 0.12, size * 0.15), center + Vector2(size * 0.2, size * 0.39), color, width * 1.4)
			draw_line(center + Vector2(-size * 0.12, size * 0.15), center + Vector2(-size * 0.43, size * 0.34), color, width * 1.4)
		&"crouch":
			draw_circle(center + Vector2(-size * 0.16, -size * 0.28), size * 0.12, color)
			draw_line(center + Vector2(-size * 0.1, -size * 0.14), center + Vector2(size * 0.17, size * 0.12), color, width * 1.5)
			draw_line(center + Vector2(0, -size * 0.03), center + Vector2(-size * 0.35, size * 0.01), color, width * 1.3)
			draw_line(center + Vector2(size * 0.13, size * 0.1), center + Vector2(size * 0.43, size * 0.1), color, width * 1.4)
			draw_line(center + Vector2(size * 0.17, size * 0.12), center + Vector2(size * 0.35, size * 0.38), color, width * 1.4)

func _is_action_held(action: StringName) -> bool:
	for touch in _touches.values():
		if str(touch.get("kind", "")) == "action" and StringName(touch.get("action", "")) == action:
			return true
	return false

func _is_action_available(action: StringName) -> bool:
	if _layout_edit_mode:
		return true
	if action == &"interact":
		return _interaction_available
	if action == &"flashlight":
		return _player_has_flashlight()
	if action == &"medical":
		return GameManager.has_item("medical_kit") and player_controller != null and float(player_controller.get("health")) < float(player_controller.get("max_health"))
	return true

var player_controller: Node

func _player_has_flashlight() -> bool:
	return player_controller != null and bool(player_controller.get("has_flashlight"))

func _player_light_is_on() -> bool:
	return player_controller != null and bool(player_controller.get("flashlight_on"))

func _layout_rect(layout_id: String, default_center: Vector2, radius: float) -> Rect2:
	return _circle_rect(_layout_center(layout_id, default_center, radius), radius)

func _layout_center(layout_id: String, default_center: Vector2, radius: float) -> Vector2:
	var positions: Dictionary = SettingsManager.get_all_settings().get("touch_layout_positions", {})
	var saved: Variant = positions.get(layout_id)
	if not (saved is Array and saved.size() >= 2):
		return default_center
	var normalized := Vector2(float(saved[0]), float(saved[1]))
	var safe_size := Vector2(maxf(_safe_rect.size.x, 1.0), maxf(_safe_rect.size.y, 1.0))
	var margin := Vector2(radius, radius)
	return Vector2(
		clampf(_safe_rect.position.x + normalized.x * safe_size.x, _safe_rect.position.x + margin.x, _safe_rect.end.x - margin.x),
		clampf(_safe_rect.position.y + normalized.y * safe_size.y, _safe_rect.position.y + margin.y, _safe_rect.end.y - margin.y)
	)

func _move_layout_control(layout_id: String, position: Vector2, commit: bool) -> void:
	var radius := _joystick_radius if layout_id == "joystick" else float((_action_rects[StringName(layout_id)] as Rect2).size.x * 0.5)
	var center := Vector2(
		clampf(position.x, _safe_rect.position.x + radius, _safe_rect.end.x - radius),
		clampf(position.y, _safe_rect.position.y + radius, _safe_rect.end.y - radius)
	)
	_settings_store_layout(layout_id, center, commit)
	if layout_id == "joystick":
		_joystick_center = center
	else:
		_action_rects[StringName(layout_id)] = _circle_rect(center, radius)
	queue_redraw()

func _settings_store_layout(layout_id: String, center: Vector2, commit: bool) -> void:
	var safe_size := Vector2(maxf(_safe_rect.size.x, 1.0), maxf(_safe_rect.size.y, 1.0))
	var normalized := Vector2(
		(center.x - _safe_rect.position.x) / safe_size.x,
		(center.y - _safe_rect.position.y) / safe_size.y
	)
	SettingsManager.set_touch_layout_position(layout_id, normalized, commit)

func _player_is_paused() -> bool:
	return player_controller != null and is_instance_valid(player_controller) and bool(player_controller.get("pause_menu").visible)
