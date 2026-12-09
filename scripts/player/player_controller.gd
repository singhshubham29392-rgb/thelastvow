extends CharacterBody3D
class_name FirstPersonPlayer
## Desktop first-person controller with center-screen interaction and Android touch buttons.

signal player_died
signal noise_emitted(position: Vector3, intensity: float)

@export var walk_speed := 4.4
@export var sprint_speed := 7.0
@export var crouch_speed := 2.2
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.0022
@export var gravity_scale := 1.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var capsule_shape: CollisionShape3D = $CollisionShape3D
@onready var interaction_prompt: Label = $HUD/InteractionPrompt
@onready var inventory_label: Label = $HUD/InventoryStatus
@onready var objective_label: Label = $HUD/ObjectiveLabel
@onready var subtitle_label: Label = $HUD/Subtitle
@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var stamina_bar: ProgressBar = $HUD/StaminaBar
@onready var pause_menu: Control = $HUD/PauseMenu
@onready var inventory_panel: PanelContainer = $HUD/InventoryPanel
@onready var inventory_detail: Label = $HUD/InventoryPanel/InventoryDetail

var has_flashlight := false
var flashlight_on := false
var is_crouching := false
var _standing_capsule_height := 1.8
var _touch_move_vector := Vector2.ZERO
var _touch_sprint_held := false
var _touch_sprint_toggled := false
var _touch_crouch_held := false
var _mobile_controls: MobileTouchControls
var stamina := 100.0
var max_stamina := 100.0
var health := 100.0
var max_health := 100.0
var is_sprinting := false
var is_dead := false
var _footsteps_playing := false
var _noise_step_timer := 0.0
var _death_overlay: CanvasLayer
var _subtitle_generation := 0

func _ready() -> void:
	add_to_group("player")
	camera.current = true
	pause_menu.set_player(self)
	_pause_menu_setup()
	SaveManager.restore_player_state(self)
	flashlight.visible = false
	has_flashlight = GameManager.has_item("flashlight")
	interaction_ray.add_exception(self)
	if capsule_shape.shape is CapsuleShape3D:
		_standing_capsule_height = (capsule_shape.shape as CapsuleShape3D).height
	if bool(SettingsManager.get_all_settings().get("touch_layout_edit_mode", false)):
		SettingsManager.set_preference("touch_layout_edit_mode", false)
	if OS.has_feature("mobile"):
		Input.emulate_mouse_from_touch = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_attach_mobile_controls()
	else:
		_attach_mobile_controls()
		if not _mobile_preview_enabled():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()

func set_gameplay_input_enabled(enabled: bool) -> void:
	set_process(enabled)
	set_physics_process(enabled)
	set_process_input(enabled)
	set_process_unhandled_input(enabled)
	if _mobile_controls:
		_mobile_controls.set_controls_visible(enabled and not pause_menu.visible)

func _unhandled_input(event: InputEvent) -> void:
	var sensitivity := float(SettingsManager.get_all_settings().get("mouse_sensitivity", mouse_sensitivity))
	var invert := -1.0 if bool(SettingsManager.get_all_settings().get("invert_camera", false)) else 1.0
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * sensitivity)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * sensitivity * invert, deg_to_rad(-82.0), deg_to_rad(82.0))
	elif event is InputEventKey and event.is_action_pressed("ui_cancel") and not pause_menu.visible:
		pause_menu.toggle_pause()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _mobile_preview_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	# Poll action state so physical keys and Android buttons share the same path.
	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("flashlight"):
		toggle_flashlight()
	if Input.is_action_just_pressed("crouch"):
		if str(SettingsManager.get_all_settings().get("crouch_mode", "toggle")) == "toggle":
			_set_crouching(not is_crouching)
	if Input.is_action_just_pressed("inventory"):
		_toggle_inventory()

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector3.ZERO
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward") + _touch_move_vector
	if input_vector.length() > 1.0:
		input_vector = input_vector.normalized()
	var wish_direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var target_speed := walk_speed
	var sprint_toggle := bool(SettingsManager.get_all_settings().get("sprint_toggle", false))
	var sprinting := (Input.is_action_pressed("sprint") or (_touch_sprint_toggled if sprint_toggle else _touch_sprint_held)) and input_vector.y < -0.1 and not is_crouching and stamina > 0.0
	is_sprinting = sprinting
	var crouch_mode := str(SettingsManager.get_all_settings().get("crouch_mode", "toggle"))
	if crouch_mode == "hold":
		_set_crouching(Input.is_action_pressed("crouch") or _touch_crouch_held)
	if is_crouching:
		target_speed = crouch_speed
	elif sprinting:
		target_speed = sprint_speed
	if sprinting and wish_direction.length_squared() > 0.0:
		stamina = maxf(0.0, stamina - 23.0 * delta)
	else:
		stamina = minf(max_stamina, stamina + 14.0 * delta)
	stamina_bar.value = stamina
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var target_velocity := wish_direction * target_speed
	horizontal_velocity = horizontal_velocity.move_toward(target_velocity, (18.0 if wish_direction.length_squared() > 0.0 else 22.0) * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
	if not is_on_floor():
		velocity.y -= get_gravity().length() * gravity_scale * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching:
		velocity.y = jump_velocity
	move_and_slide()
	_update_interaction_prompt()
	_update_footsteps()

func take_damage(amount: float) -> void:
	if amount <= 0.0 or is_dead:
		return
	health = maxf(0.0, health - amount)
	health_bar.value = health
	if _mobile_controls:
		_mobile_controls.queue_redraw()
	if health <= 0.0:
		_die()

func set_objective(text: String) -> void:
	objective_label.text = text

func show_subtitle(text: String, duration_seconds: float) -> void:
	var settings := SettingsManager.get_all_settings()
	if not bool(settings.get("subtitles", true)) or not is_instance_valid(subtitle_label):
		return
	_subtitle_generation += 1
	var generation := _subtitle_generation
	subtitle_label.text = text
	subtitle_label.add_theme_font_size_override("font_size", int(settings.get("subtitle_size", 25)))
	subtitle_label.visible = true
	await get_tree().create_timer(maxf(duration_seconds, 0.1), false).timeout
	if generation == _subtitle_generation and is_instance_valid(subtitle_label):
		subtitle_label.visible = false

func clear_subtitle(expected_text: String = "") -> void:
	if not is_instance_valid(subtitle_label):
		return
	if expected_text.is_empty() or subtitle_label.text == expected_text:
		_subtitle_generation += 1
		subtitle_label.visible = false

func acquire_flashlight() -> void:
	has_flashlight = true
	GameManager.add_item("flashlight")
	toggle_flashlight(true)
	_update_hud()

func toggle_flashlight(force_on: bool = false) -> void:
	if not has_flashlight:
		return
	flashlight_on = true if force_on else not flashlight_on
	flashlight.visible = flashlight_on
	_update_hud()

func _try_interact() -> void:
	interaction_ray.force_raycast_update()
	if not interaction_ray.is_colliding():
		return
	var target := interaction_ray.get_collider() as Node
	if target != null and target.has_method("interact"):
		target.interact(self)

func _update_interaction_prompt() -> void:
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		var target := interaction_ray.get_collider() as Node
		if target != null and target.has_method("interact") and target.has_method("get_interaction_prompt"):
			interaction_prompt.text = "[E / USE] " + str(target.get_interaction_prompt())
			interaction_prompt.visible = true
			if _mobile_controls:
				_mobile_controls.set_interaction_available(true)
			return
	interaction_prompt.visible = false
	if _mobile_controls:
		_mobile_controls.set_interaction_available(false)

func _update_hud() -> void:
	if not is_node_ready():
		return
	var key_state := "KEY [FOUND]" if GameManager.has_item("castle_key") else "KEY [MISSING]"
	var flashlight_state := "LIGHT [ON]" if flashlight_on else ("LIGHT [OFF]" if has_flashlight else "LIGHT [NOT FOUND]")
	inventory_label.text = "%s   |   %s" % [key_state, flashlight_state]
	if is_instance_valid(inventory_detail):
		inventory_detail.text = "FLASHLIGHT     %s\nMEDICAL KIT   %s\nCASTLE KEY     %s" % [
			"CARRIED" if GameManager.has_item("flashlight") else "NOT FOUND",
			"CARRIED" if GameManager.has_item("medical_kit") else "NOT FOUND",
			"CARRIED" if GameManager.has_item("castle_key") else "NOT FOUND",
		]
	if _mobile_controls:
		_mobile_controls.queue_redraw()

func _pause_menu_setup() -> void:
	pause_menu.pause_toggled.connect(_on_pause_toggled)
	if not SettingsManager.preference_changed.is_connected(_on_player_preference_changed):
		SettingsManager.preference_changed.connect(_on_player_preference_changed)
	_update_hud()

func _on_player_preference_changed(key: String, value: Variant) -> void:
	if key == "touch_layout_edit_mode" and _mobile_controls:
		_mobile_controls.set_controls_visible(bool(value) or not pause_menu.visible)
	elif key == "subtitles" and not bool(value):
		clear_subtitle()
	elif key == "subtitle_size" and is_instance_valid(subtitle_label):
		subtitle_label.add_theme_font_size_override("font_size", int(value))

func _on_pause_toggled(paused: bool) -> void:
	get_tree().paused = paused
	if _mobile_controls:
		_mobile_controls.set_controls_visible(not paused or bool(SettingsManager.get_all_settings().get("touch_layout_edit_mode", false)))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused or OS.has_feature("mobile") or _mobile_preview_enabled() else Input.MOUSE_MODE_CAPTURED
	_pause_scene_audio(paused)
	if paused:
		_touch_sprint_toggled = false
		_set_footsteps_playing(false)

func _update_footsteps() -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and horizontal_speed > 0.55
	_set_footsteps_playing(moving)
	if moving:
		_noise_step_timer -= get_physics_process_delta_time()
		if _noise_step_timer <= 0.0:
			_noise_step_timer = 0.42 if is_sprinting else (0.72 if is_crouching else 0.58)
			noise_emitted.emit(global_position, 1.0 if is_sprinting else (0.32 if is_crouching else 0.62))

func _set_footsteps_playing(playing: bool) -> void:
	if _footsteps_playing == playing:
		return
	_footsteps_playing = playing
	AudioManager.set_looping_sfx("forest_footsteps", playing, -12.0)

func _set_crouching(enabled: bool) -> void:
	if is_crouching == enabled or not (capsule_shape.shape is CapsuleShape3D):
		return
	if not enabled and not _has_standing_clearance():
		return
	is_crouching = enabled
	var shape := (capsule_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	shape.height = 1.12 if enabled else _standing_capsule_height
	capsule_shape.shape = shape
	capsule_shape.position.y = shape.height * 0.5
	var tween := create_tween()
	tween.tween_property(head, "position:y", 0.94 if enabled else 1.58, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if _mobile_controls:
		_mobile_controls.queue_redraw()

func _attach_mobile_controls() -> void:
	var packed := load("res://scenes/player/MobileTouchControls.tscn") as PackedScene
	if packed == null:
		push_error("MobileTouchControls scene is missing")
		return
	_mobile_controls = packed.instantiate() as MobileTouchControls
	_mobile_controls.name = "MobileTouchControls"
	_mobile_controls.player_controller = self
	$HUD.add_child(_mobile_controls)
	_mobile_controls.movement_changed.connect(func(value: Vector2) -> void: _touch_move_vector = value)
	_mobile_controls.camera_dragged.connect(_on_touch_camera_dragged)
	_mobile_controls.action_pressed.connect(_on_touch_action_pressed)
	_mobile_controls.action_released.connect(_on_touch_action_released)
	_mobile_controls.refresh_enabled()

func _on_touch_camera_dragged(relative: Vector2) -> void:
	if pause_menu.visible or inventory_panel.visible:
		return
	var settings := SettingsManager.get_all_settings()
	var touch_scale := float(settings.get("touch_sensitivity", 1.0))
	var invert := -1.0 if bool(settings.get("invert_camera", false)) else 1.0
	rotate_y(-relative.x * mouse_sensitivity * touch_scale * 1.35)
	head.rotation.x = clampf(head.rotation.x - relative.y * mouse_sensitivity * touch_scale * 1.35 * invert, deg_to_rad(-82.0), deg_to_rad(82.0))

func _on_touch_action_pressed(action: StringName) -> void:
	match action:
		&"interact": _try_interact()
		&"flashlight": toggle_flashlight()
		&"medical": use_medical_kit()
		&"inventory": _toggle_inventory()
		&"pause": pause_menu.toggle_pause()
		&"sprint":
			if bool(SettingsManager.get_all_settings().get("sprint_toggle", false)):
				_touch_sprint_toggled = not _touch_sprint_toggled
			else:
				_touch_sprint_held = true
		&"crouch":
			if str(SettingsManager.get_all_settings().get("crouch_mode", "toggle")) == "toggle":
				_set_crouching(not is_crouching)
			else:
				_touch_crouch_held = true
	if _mobile_controls:
		_mobile_controls.queue_redraw()

func _on_touch_action_released(action: StringName) -> void:
	if action == &"sprint":
		_touch_sprint_held = false
	elif action == &"crouch":
		_touch_crouch_held = false

func _toggle_inventory() -> void:
	inventory_panel.visible = not inventory_panel.visible
	if _mobile_controls:
		_mobile_controls.set_look_blocked(inventory_panel.visible)
	_update_hud()

func use_medical_kit() -> bool:
	if health >= max_health or not GameManager.remove_item("medical_kit"):
		return false
	health = minf(max_health, health + 45.0)
	health_bar.value = health
	_update_hud()
	SaveManager.save_game()
	return true

func _has_standing_clearance() -> bool:
	var standing := (capsule_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	standing.height = _standing_capsule_height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing
	query.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, standing.height * 0.5, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _mobile_preview_enabled() -> bool:
	return bool(SettingsManager.get_all_settings().get("mobile_control_preview", false))

func _pause_scene_audio(paused: bool) -> void:
	AudioManager.set_audio_paused(paused)
	var scene := get_tree().current_scene
	if scene == null:
		return
	var pending: Array[Node] = [scene]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is AudioStreamPlayer:
			(node as AudioStreamPlayer).stream_paused = paused
		elif node is AudioStreamPlayer2D:
			(node as AudioStreamPlayer2D).stream_paused = paused
		elif node is AudioStreamPlayer3D:
			(node as AudioStreamPlayer3D).stream_paused = paused
		for child in node.get_children():
			pending.append(child)

func _die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector3.ZERO
	_set_footsteps_playing(false)
	set_gameplay_input_enabled(false)
	player_died.emit()
	_show_death_overlay()

func _show_death_overlay() -> void:
	if is_instance_valid(_death_overlay):
		return
	_death_overlay = CanvasLayer.new()
	_death_overlay.name = "PlayerDeathOverlay"
	_death_overlay.layer = 110
	_death_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_death_overlay)
	var background := ColorRect.new()
	background.color = Color(0.005, 0.004, 0.008, 0.88)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	_death_overlay.add_child(background)
	var panel := VBoxContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-180.0, -82.0)
	panel.size = Vector2(360.0, 164.0)
	panel.add_theme_constant_override("separation", 22)
	_death_overlay.add_child(panel)
	var title := Label.new()
	title.text = "KHUSHI HAS FALLEN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.78, 0.69, 0.64))
	panel.add_child(title)
	var retry := Button.new()
	retry.text = "RETRY FROM LAST CHECKPOINT"
	retry.custom_minimum_size = Vector2(320.0, 58.0)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.pressed.connect(_retry_from_checkpoint)
	panel.add_child(retry)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _retry_from_checkpoint() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if bool(SettingsManager.get_all_settings().get("touch_layout_edit_mode", false)):
			SettingsManager.set_preference("touch_layout_edit_mode", false)
		if _mobile_controls:
			_mobile_controls.clear_active_inputs()
		_touch_sprint_held = false
		_touch_sprint_toggled = false
		_touch_crouch_held = false
		if not pause_menu.visible:
			pause_menu.toggle_pause()

func _exit_tree() -> void:
	if _mobile_controls:
		_mobile_controls.clear_active_inputs()
