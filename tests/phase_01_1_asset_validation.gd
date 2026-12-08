extends SceneTree
## Focused smoke validation for the Phase 01.1 reusable asset wrappers.

const WRAPPERS := [
	"res://scenes/environment/vehicles/Car_Free_01.tscn",
	"res://scenes/environment/trees/StylizedTree.tscn",
	"res://scenes/environment/foliage/GrassClump.tscn",
	"res://scenes/environment/foliage/GrassPatches.tscn",
	"res://scenes/environment/foliage/RealBush.tscn",
	"res://scenes/environment/terrain/BarrenSoil.tscn",
	"res://scenes/environment/terrain/MudTerrain.tscn",
	"res://scenes/environment/terrain/GravelRoad.tscn",
]

var _errors := 0
var _validated_wrappers := 0
var _validated_rocks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for path in WRAPPERS:
		print("VALIDATING_WRAPPER: ", path)
		var packed := load(path) as PackedScene
		if packed == null:
			_fail("Could not load wrapper: " + path)
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		if _count_nodes_of_type(instance, MeshInstance3D) == 0:
			_fail("Wrapper contains no loaded meshes: " + path)
		else:
			_validated_wrappers += 1
		instance.queue_free()
		await process_frame
	for index in range(1, 71):
		var path := "res://scenes/environment/rocks/rock_%02d.tscn" % index
		var packed := load(path) as PackedScene
		if packed == null:
			_fail("Could not load rock variant: " + path)
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		if _count_nodes_of_type(instance, MeshInstance3D) != 1 or _count_nodes_of_type(instance, CollisionShape3D) != 1:
			_fail("Rock variant should have one mesh and one collision shape: " + path)
		else:
			_validated_rocks += 1
		instance.queue_free()
		await process_frame
	if _errors == 0:
		print("PHASE_01_1_ASSET_LOAD_PASS: %d reusable wrappers and %d individual rock variants" % [_validated_wrappers, _validated_rocks])
	else:
		push_error("PHASE_01_1_ASSET_LOAD_FAIL: %d errors" % _errors)
	quit(1 if _errors > 0 else 0)

func _count_nodes_of_type(node: Node, type: Variant) -> int:
	var count := 1 if is_instance_of(node, type) else 0
	for child in node.get_children():
		count += _count_nodes_of_type(child, type)
	return count

func _fail(message: String) -> void:
	_errors += 1
	push_error(message)
