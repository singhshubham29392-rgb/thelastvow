extends CharacterBody3D
class_name FirstPersonPlayer
## Desktop first-person controller with center-screen interaction and Android touch buttons.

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
@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var stamina_bar: ProgressBar = $HUD/StaminaBar
@onready var pause_menu: Control = $HUD/PauseMenu
@onready var inventory_panel: PanelContainer = $HUD/InventoryPanel
@onready var inventory_detail: Label = $HUD/InventoryPanel/InventoryDetail

var has_flashlight := false
var flashlight_on := false
var is_crouching := false
var _standing_capsule_height := 1.8
var _touch_buttons: Array[Button] = []
var stamina := 100.0
var max_stamina := 100.0
var health := 100.0
var max_health := 100.0

func _ready() -> void:
	add_to_group("player")
	camera.current = true
	pause_menu.set_player(self)
	_pause_menu_setup()
	flashlight.visible = false
	has_flashlight = GameManager.has_item("flashlight")
	interaction_ray.add_exception(self)
	if capsule_shape.shape is CapsuleShape3D:
		_standing_capsule_height = (capsule_shape.shape as CapsuleShape3D).height
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_add_touch_controls()
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
	elif event is InputEventScreenDrag and OS.has_feature("mobile"):
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size
		if event.position.y < viewport_size.y - 270.0 and event.position.x > viewport_size.x * 0.28:
			rotate_y(-event.relative.x * mouse_sensitivity * 1.35)
			head.rotation.x = clampf(head.rotation.x - event.relative.y * mouse_sensitivity * 1.35, deg_to_rad(-82.0), deg_to_rad(82.0))
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	# Poll action state so physical keys and Android buttons share the same path.
	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("flashlight"):
		toggle_flashlight()
	if Input.is_action_just_pressed("crouch"):
		_set_crouching(not is_crouching)
	if Input.is_action_just_pressed("inventory"):
		inventory_panel.visible = not inventory_panel.visible
		_update_hud()

func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var wish_direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var target_speed := walk_speed
	var sprinting := Input.is_action_pressed("sprint") and input_vector.y < -0.1 and not is_crouching and stamina > 0.0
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

func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	health_bar.value = health

func set_objective(text: String) -> void:
	objective_label.text = text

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
		if target != null and target.has_method("get_interaction_prompt"):
			interaction_prompt.text = "[E / USE] " + str(target.get_interaction_prompt())
			interaction_prompt.visible = true
			return
	interaction_prompt.visible = false

func _update_hud() -> void:
	if not is_node_ready():
		return
	var key_state := "CASTLE KEY  [FOUND]" if GameManager.has_item("castle_key") else "CASTLE KEY  [MISSING]"
	var flashlight_state := "FLASHLIGHT  [ON]" if flashlight_on else ("FLASHLIGHT  [OFF]" if has_flashlight else "FLASHLIGHT  [NOT FOUND]")
	inventory_label.text = "%s   |   %s" % [key_state, flashlight_state]
	if is_instance_valid(inventory_detail):
		inventory_detail.text = "FLASHLIGHT     %s\nMEDICAL KIT   %s\nCASTLE KEY     %s" % [
			"CARRIED" if GameManager.has_item("flashlight") else "NOT FOUND",
			"CARRIED" if GameManager.has_item("medical_kit") else "NOT FOUND",
			"CARRIED" if GameManager.has_item("castle_key") else "NOT FOUND",
		]

func _pause_menu_setup() -> void:
	pause_menu.pause_toggled.connect(_on_pause_toggled)
	_update_hud()

func _on_pause_toggled(paused: bool) -> void:
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else (Input.MOUSE_MODE_CAPTURED if not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE)

func _set_crouching(enabled: bool) -> void:
	if is_crouching == enabled or not (capsule_shape.shape is CapsuleShape3D):
		return
	is_crouching = enabled
	var shape := (capsule_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
	shape.height = 1.12 if enabled else _standing_capsule_height
	capsule_shape.shape = shape
	capsule_shape.position.y = shape.height * 0.5
	head.position.y = 0.94 if enabled else 1.58

func _add_touch_controls() -> void:
	var layer := Control.new()
	layer.name = "AndroidTouchControls"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(layer)
	_add_touch_button(layer, "↑", "move_forward", Vector2(86, -190), Vector2(82, 68))
	_add_touch_button(layer, "↓", "move_backward", Vector2(86, -70), Vector2(82, 68))
	_add_touch_button(layer, "←", "move_left", Vector2(8, -130), Vector2(72, 68))
	_add_touch_button(layer, "→", "move_right", Vector2(174, -130), Vector2(72, 68))
	_add_touch_button(layer, "RUN", "sprint", Vector2(8, -58), Vector2(82, 54))
	_add_touch_button(layer, "JUMP", "jump", Vector2(-96, -190), Vector2(86, 66), true)
	_add_touch_button(layer, "USE", "interact", Vector2(-96, -112), Vector2(86, 66), true)
	_add_touch_button(layer, "LIGHT", "flashlight", Vector2(-96, -34), Vector2(86, 66), true)
	_add_touch_button(layer, "CROUCH", "crouch", Vector2(-190, -34), Vector2(86, 66), true)
	var pause_button := Button.new()
	pause_button.text = "Ⅱ"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -78.0
	pause_button.offset_right = -18.0
	pause_button.offset_top = 18.0
	pause_button.offset_bottom = 78.0
	pause_button.pressed.connect(pause_menu.toggle_pause)
	layer.add_child(pause_button)

func _add_touch_button(layer: Control, caption: String, action: StringName, offset: Vector2, button_size: Vector2, right_side: bool = false) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.size = button_size
	button.modulate = Color(1.0, 1.0, 1.0, 0.72)
	button.anchor_left = 1.0 if right_side else 0.0
	button.anchor_right = 1.0 if right_side else 0.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_right = offset.x + button_size.x
	button.offset_top = offset.y
	button.offset_bottom = offset.y + button_size.y
	button.button_down.connect(func() -> void: Input.action_press(action))
	button.button_up.connect(func() -> void: Input.action_release(action))
	layer.add_child(button)
	_touch_buttons.append(button)
