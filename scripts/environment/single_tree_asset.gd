extends Node3D
class_name SingleTreeAsset
## Extracts one tree from the bundled seven-tree GLB and normalizes its origin and import scale.

const SOURCE_SCENE: PackedScene = preload("res://assets/trees.glb")

@export var tree_node_name := "tree1"
@export_range(0.0001, 0.02, 0.0001) var model_scale := 0.0015
@export_range(0.05, 0.5, 0.01) var trunk_collision_radius := 0.13

func _ready() -> void:
	var source_root := SOURCE_SCENE.instantiate()
	add_child(source_root)
	var tree_root := _find_named_node(source_root, tree_node_name)
	if tree_root == null:
		push_error("SingleTreeAsset: could not find tree node '%s' in the source GLB" % tree_node_name)
		source_root.queue_free()
		return
	var source_meshes: Array[MeshInstance3D] = []
	_collect_meshes(tree_root, source_meshes)
	var bounds := _tree_local_bounds(tree_root, source_meshes)
	var visual_root := Node3D.new()
	visual_root.name = "NormalizedTreeVisual"
	visual_root.scale = Vector3.ONE * model_scale
	visual_root.position = Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z) * model_scale
	add_child(visual_root)
	var root_inverse: Transform3D = Transform3D.IDENTITY
	for source_mesh in source_meshes:
		var mesh_copy := MeshInstance3D.new()
		mesh_copy.name = source_mesh.name
		mesh_copy.mesh = source_mesh.mesh
		mesh_copy.transform = root_inverse * _relative_transform(tree_root, source_mesh)
		_repair_surface_materials(source_mesh, mesh_copy)
		visual_root.add_child(mesh_copy)
	_add_trunk_collision(bounds.size.y * model_scale)
	source_root.free()

func _find_named_node(node: Node, target_name: String) -> Node:
	if node.name == target_name:
		return node
	for child in node.get_children():
		var result := _find_named_node(child, target_name)
		if result != null:
			return result
	return null

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func _tree_local_bounds(tree_root: Node, meshes: Array[MeshInstance3D]) -> AABB:
	var result := AABB()
	var first := true
	var root_inverse: Transform3D = Transform3D.IDENTITY
	for mesh_instance in meshes:
		var relative := root_inverse * _relative_transform(tree_root, mesh_instance)
		var bounds := _transformed_bounds(mesh_instance.get_aabb(), relative)
		for point in [bounds.position, bounds.end]:
			if first:
				result = AABB(point, Vector3.ZERO)
				first = false
			else:
				result = result.expand(point)
	return result

func _relative_transform(root: Node, node: Node3D) -> Transform3D:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current != root and current != null:
		if current is Node3D:
			chain.push_front(current as Node3D)
		current = current.get_parent()
	var result := Transform3D.IDENTITY
	for item in chain:
		result = result * item.transform
	return result

func _repair_surface_materials(source_mesh: MeshInstance3D, target_mesh: MeshInstance3D) -> void:
	for surface_index in source_mesh.mesh.get_surface_count():
		var source_material := source_mesh.get_active_material(surface_index) as StandardMaterial3D
		if source_material == null:
			continue
		var material := source_material.duplicate(true) as StandardMaterial3D
		material.roughness = 0.95
		material.metallic = 0.0
		if material.resource_name.to_lower().contains("deadbranch"):
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			material.alpha_scissor_threshold = 0.35
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		target_mesh.set_surface_override_material(surface_index, material)

func _add_trunk_collision(height: float) -> void:
	var body := StaticBody3D.new()
	body.name = "SimplifiedTrunkCollision"
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = trunk_collision_radius
	shape.height = maxf(height * 0.78, 0.8)
	collision.shape = shape
	collision.position.y = shape.height * 0.5
	body.add_child(collision)
	add_child(body)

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
