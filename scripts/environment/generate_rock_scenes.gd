extends SceneTree
## One-time source-preserving extractor for the individual meshes in the 70-rock GLB.

const SOURCE_PATH := "res://assets/70_stylized_rocks.glb"
const OUTPUT_DIR := "res://scenes/environment/rocks"

func _initialize() -> void:
	call_deferred("_generate")

func _generate() -> void:
	var output_absolute := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(output_absolute)
	var source_scene := load(SOURCE_PATH) as PackedScene
	if source_scene == null:
		push_error("Rock generator could not load " + SOURCE_PATH)
		quit(1)
		return
	var source_root := source_scene.instantiate()
	root.add_child(source_root)
	await process_frame
	var source_meshes: Array[MeshInstance3D] = []
	_collect_meshes(source_root, source_meshes)
	if source_meshes.size() != 70:
		push_error("Expected 70 rock mesh nodes; found %d" % source_meshes.size())
		quit(1)
		return
	for index in source_meshes.size():
		var source_mesh := source_meshes[index]
		var variant_root := Node3D.new()
		variant_root.name = "Rock%02d" % (index + 1)
		var relative_transform: Transform3D = source_root.global_transform.affine_inverse() * source_mesh.global_transform
		var bounds := _transformed_bounds(source_mesh.get_aabb(), relative_transform)
		var offset := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
		var visual := MeshInstance3D.new()
		visual.name = "Visual"
		visual.mesh = source_mesh.mesh
		visual.transform = relative_transform
		visual.position += offset
		variant_root.add_child(visual)
		visual.owner = variant_root
		var body := StaticBody3D.new()
		body.name = "StaticBody3D"
		body.transform = relative_transform
		body.position += offset
		variant_root.add_child(body)
		body.owner = variant_root
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		collision.shape = source_mesh.mesh.create_convex_shape()
		body.add_child(collision)
		collision.owner = variant_root
		var packed := PackedScene.new()
		var pack_error := packed.pack(variant_root)
		if pack_error != OK:
			push_error("Could not pack rock variant %d: %s" % [index + 1, error_string(pack_error)])
			variant_root.free()
			quit(1)
			return
		var scene_path := "%s/rock_%02d.tscn" % [OUTPUT_DIR, index + 1]
		var save_error := ResourceSaver.save(packed, scene_path)
		if save_error != OK:
			push_error("Could not save %s: %s" % [scene_path, error_string(save_error)])
			variant_root.free()
			quit(1)
			return
		variant_root.free()
	print("ROCK_VARIANTS_GENERATED: 70 individual scenes under ", OUTPUT_DIR)
	source_root.queue_free()
	quit()

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func _transformed_bounds(bounds: AABB, transform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var point := transform * Vector3(x, y, z)
				if first:
					result = AABB(point, Vector3.ZERO)
					first = false
				else:
					result = result.expand(point)
	return result
