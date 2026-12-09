extends LockableGateBase
class_name CastleEntranceGate
## Driveway Gate Old entrance. The source FBX is kept intact; only scene-local pivots,
## collision, materials, lantern lights, interaction and exit behavior are added.

signal chapter_exit_triggered

const GATE_IRON := preload("res://materials/blackwood_gate_iron.tres")
const GATE_STONE := preload("res://materials/blackwood_gate_stone.tres")
const LANTERN_LOWER := preload("res://materials/blackwood_gate_lantern_lower.tres")
const LANTERN_UPPER := preload("res://materials/blackwood_gate_lantern_upper.tres")

@onready var left_lantern: OmniLight3D = $LeftLanternLight
@onready var right_lantern: OmniLight3D = $RightLanternLight
@onready var exit_area: Area3D = $ChapterExitArea

var _flicker_timer: Timer
var _flicker_rng := RandomNumberGenerator.new()
var _exit_sent := false

func _ready() -> void:
	super._ready()
	_flicker_rng.randomize()
	exit_area.body_entered.connect(_on_exit_body_entered)
	_flicker_timer = Timer.new()
	_flicker_timer.wait_time = 0.11
	_flicker_timer.timeout.connect(_flicker_lanterns)
	add_child(_flicker_timer)
	_flicker_timer.start()

func _reparent_leaf_meshes() -> void:
	var gate_main := get_node_or_null("ArtRoot/GateModel/Ancient_Gate_Model/gate_main")
	if gate_main == null:
		push_error("CastleEntranceGate: imported gate_main node was not found in gate_fbx.fbx")
		return
	left_leaf.position = Vector3(0.391, 0.0, 0.0)
	right_leaf.position = Vector3(-0.391, 0.0, 0.0)
	var left_mesh := gate_main.get_node_or_null("gate_left")
	var right_mesh := gate_main.get_node_or_null("gate_right")
	if left_mesh == null or right_mesh == null:
		push_error("CastleEntranceGate: both imported gate leaf meshes are required")
		return
	left_mesh.reparent(left_leaf, true)
	right_mesh.reparent(right_leaf, true)
	# The FBX stores the leaf half-width in its mesh-node translation already.
	# Remove that duplicate X offset after reparenting so the closed leaves meet
	# at the road center while retaining their imported height and depth offsets.
	left_mesh.position.x = 0.0
	right_mesh.position.x = 0.0

func _apply_material_repairs(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh != null:
			var material_name := ""
			if child.mesh.get_surface_count() > 0:
				var source_material: Material = child.get_active_material(0)
				if source_material != null:
					material_name = source_material.resource_name.to_lower()
			if material_name.contains("pillar"):
				child.material_override = GATE_STONE
			elif material_name.contains("light_lower"):
				child.material_override = LANTERN_LOWER
			elif material_name.contains("light_upper"):
				child.material_override = LANTERN_UPPER
			else:
				child.material_override = GATE_IRON
		_apply_material_repairs(child)

func _flicker_lanterns() -> void:
	for light in [left_lantern, right_lantern]:
		var energy := _flicker_rng.randf_range(0.88, 1.08)
		if _flicker_rng.randf() < 0.025:
			energy = _flicker_rng.randf_range(0.22, 0.55)
		light.light_energy = energy

func _on_exit_body_entered(body: Node3D) -> void:
	if _exit_sent or not body.is_in_group("player") or not is_unlocked or not is_open:
		return
	_exit_sent = true
	chapter_exit_triggered.emit()
	GameManager.session_started = true
	GameManager.set_chapter("chapter_02")
	GameManager.unlock_chapter("chapter_02")
	SaveManager.save_game()
	# Area3D body_entered is a physics callback; defer scene replacement until
	# the physics step completes so the gate/player collision objects are removed safely.
	call_deferred("_transition_to_chapter_02")

func _transition_to_chapter_02() -> void:
	SceneManager.change_to("res://scenes/chapters/chapter_02/chapter_02.tscn")
