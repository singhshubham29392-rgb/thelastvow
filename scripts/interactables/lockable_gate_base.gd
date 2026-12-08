extends Node3D
class_name LockableGateBase
## Shared tested key, prompt, two-leaf motion, collision and SFX behavior for gate scenes.

signal unlocked
signal gate_opened
signal gate_closed

@export var required_key_id := "castle_key"
@export var required_key_name := "Castle Key"
@export var consume_key_on_unlock := false
@export var locked_on_start := true
@export var opening_angle_degrees := 95.0
@export var opening_duration := 2.6
@export var gate_open_sound: AudioStream

const LEFT_LEAF_PARTS := ["object4", "object5", "object6", "object15"]
const RIGHT_LEAF_PARTS := ["object2", "object3", "object7", "object13", "object14"]
const WOOD_MATERIAL: Material = preload("res://materials/castle_gate_wood.tres")
const STONE_MATERIAL: Material = preload("res://materials/castle_gate_stone.tres")
const IRON_MATERIAL: Material = preload("res://materials/castle_gate_iron.tres")

@onready var gate_model: Node3D = $ArtRoot/GateModel
@onready var left_leaf: AnimatableBody3D = $ArtRoot/LeftLeafPivot
@onready var right_leaf: AnimatableBody3D = $ArtRoot/RightLeafPivot
@onready var interaction_area: Area3D = $InteractionArea
@onready var sound_player: AudioStreamPlayer3D = get_node_or_null("GateOpenSound") as AudioStreamPlayer3D

var is_unlocked := false
var is_open := false
var _active_player: Node3D
var _motion_tween: Tween
var _prompt_layer: CanvasLayer
var _prompt: Label

func _ready() -> void:
	is_unlocked = not locked_on_start
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)
	_reparent_leaf_meshes()
	_apply_material_repairs($ArtRoot)
	_build_interaction_prompt()
	_update_prompt()

func _process(_delta: float) -> void:
	if _active_player != null and Input.is_action_just_pressed("interact"):
		interact(_active_player)
	_update_prompt()

func interact(_actor: Node = null) -> void:
	if not is_unlocked:
		if not GameManager.has_item(required_key_id):
			return
		if consume_key_on_unlock:
			GameManager.remove_item(required_key_id)
		is_unlocked = true
		unlocked.emit()
		open_gate()
		return
	if not is_open:
		open_gate()

func open_gate() -> void:
	if not is_unlocked or is_open:
		return
	is_open = true
	if _motion_tween and _motion_tween.is_running():
		_motion_tween.kill()
	_motion_tween = create_tween().set_parallel(true)
	_motion_tween.tween_property(left_leaf, "rotation:y", deg_to_rad(-opening_angle_degrees), opening_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.tween_property(right_leaf, "rotation:y", deg_to_rad(opening_angle_degrees), opening_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.finished.connect(func() -> void: gate_opened.emit())
	_play_open_sound()
	_update_prompt()

func close_gate() -> void:
	if not is_open:
		return
	if _motion_tween and _motion_tween.is_running():
		_motion_tween.kill()
	is_open = false
	_motion_tween = create_tween().set_parallel(true)
	_motion_tween.tween_property(left_leaf, "rotation:y", 0.0, opening_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.tween_property(right_leaf, "rotation:y", 0.0, opening_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.finished.connect(func() -> void: gate_closed.emit())
	_update_prompt()

func _reparent_leaf_meshes() -> void:
	var left_hinge := Vector3(-5.791, -0.473, 1.164)
	var right_hinge := Vector3(5.791, -0.473, 1.164)
	left_leaf.position = left_hinge
	right_leaf.position = right_hinge
	for mesh_name in LEFT_LEAF_PARTS:
		_reparent_model_part(mesh_name, left_leaf)
	for mesh_name in RIGHT_LEAF_PARTS:
		_reparent_model_part(mesh_name, right_leaf)

func _reparent_model_part(mesh_name: String, hinge: Node3D) -> void:
	var part := gate_model.get_node_or_null(mesh_name)
	if part == null:
		push_warning("LockableGateBase: expected imported model part is missing: %s" % mesh_name)
		return
	part.reparent(hinge, true)

func _apply_material_repairs(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh != null:
			var material_name := ""
			var source_material: Material = child.get_active_material(0) if child.mesh.get_surface_count() > 0 else null
			if source_material != null:
				material_name = source_material.resource_name
			match material_name:
				"Magenta": child.material_override = WOOD_MATERIAL
				"Blue": child.material_override = IRON_MATERIAL
				_: child.material_override = STONE_MATERIAL
		_apply_material_repairs(child)

func _build_interaction_prompt() -> void:
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "InteractionPrompt"
	add_child(_prompt_layer)
	var full_rect := Control.new()
	full_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_layer.add_child(full_rect)
	_prompt = Label.new()
	_prompt.anchor_left = 0.15
	_prompt.anchor_top = 0.78
	_prompt.anchor_right = 0.85
	_prompt.anchor_bottom = 0.9
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_prompt.add_theme_constant_override("shadow_offset_x", 2)
	_prompt.add_theme_constant_override("shadow_offset_y", 2)
	full_rect.add_child(_prompt)

func _update_prompt() -> void:
	if _prompt == null:
		return
	_prompt.visible = _active_player != null
	if _active_player == null:
		return
	if not is_unlocked:
		_prompt.text = "[E] Unlock and open" if GameManager.has_item(required_key_id) else "Requires %s" % required_key_name
	elif not is_open:
		_prompt.text = "[E] Open gate"
	else:
		_prompt.text = "Gate is open"

func _on_interaction_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_active_player = body
		_update_prompt()

func _on_interaction_body_exited(body: Node3D) -> void:
	if body == _active_player:
		_active_player = null
		_update_prompt()

func _play_open_sound() -> void:
	if gate_open_sound == null or sound_player == null or sound_player.playing:
		return
	sound_player.stream = gate_open_sound
	sound_player.bus = "SFX"
	sound_player.play()
