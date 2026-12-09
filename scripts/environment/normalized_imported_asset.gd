extends Node3D
class_name NormalizedImportedAsset
## Applies a reversible wrapper transform, per-instance material repair, and optional simple floor collision.

@export var source_node_path: NodePath = ^"Source"
@export_range(0.001, 10.0, 0.001) var model_scale := 1.0
@export var recenter_on_xz := true
@export var place_bottom_on_floor := true
@export var repair_foliage_materials := false
@export var material_override: Material
@export var create_floor_collision := false
@export var minimum_collision_thickness := 0.08

func _ready() -> void:
	var source := get_node_or_null(source_node_path)
	if source == null:
		push_error("NormalizedImportedAsset: source node not found: %s" % source_node_path)
		return
	var mesh_instances: Array[MeshInstance3D] = []
	_collect_meshes(source, mesh_instances)
	if mesh_instances.is_empty():
		push_warning("NormalizedImportedAsset: source scene contains no mesh instances")
		return
	var bounds := _combined_bounds(source, mesh_instances)
	source.scale = Vector3.ONE * model_scale
	var offset := Vector3.ZERO
	if recenter_on_xz:
		offset.x = -bounds.get_center().x
		offset.z = -bounds.get_center().z
	if place_bottom_on_floor:
		offset.y = -bounds.position.y
	source.position = offset * model_scale
	for mesh_instance in mesh_instances:
		_apply_materials(mesh_instance)
	if create_floor_collision:
		_add_floor_collision(bounds.size * model_scale)

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func _combined_bounds(source: Node, meshes: Array[MeshInstance3D]) -> AABB:
	var result := AABB()
	var first := true
	for mesh_instance in meshes:
		var relative := _relative_transform(source, mesh_instance)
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

func _apply_materials(mesh_instance: MeshInstance3D) -> void:
	if material_override != null:
		mesh_instance.material_override = material_override
		return
	if not repair_foliage_materials:
		return
	if mesh_instance.mesh is ArrayMesh:
		mesh_instance.mesh = (mesh_instance.mesh as ArrayMesh).duplicate(true)
	for surface_index in mesh_instance.mesh.get_surface_count():
		var source_material := mesh_instance.get_active_material(surface_index) as StandardMaterial3D
		if source_material == null:
			var fallback := StandardMaterial3D.new()
			fallback.resource_name = "RepairedFoliageSurface"
			fallback.albedo_color = Color(0.26, 0.32, 0.20, 1.0)
			fallback.roughness = 0.96
			fallback.metallic = 0.0
			fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh_instance.set_surface_override_material(surface_index, fallback)
			continue
		var material := source_material.duplicate(true) as StandardMaterial3D
		material.roughness = 0.9
		material.metallic = 0.0
		material.normal_scale = minf(material.normal_scale, 0.85)
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.35
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh_instance.set_surface_override_material(surface_index, material)
	if mesh_instance.mesh is ArrayMesh:
		var array_mesh := mesh_instance.mesh as ArrayMesh
		if array_mesh.shadow_mesh != null:
			var shadow := array_mesh.shadow_mesh.duplicate() as ArrayMesh
			if shadow != null:
				for surface_index in shadow.get_surface_count():
					if shadow.surface_get_material(surface_index) == null:
						var fallback_shadow := StandardMaterial3D.new()
						fallback_shadow.albedo_color = Color(0.26, 0.32, 0.20, 1.0)
						fallback_shadow.roughness = 1.0
						shadow.surface_set_material(surface_index, fallback_shadow)
				array_mesh.shadow_mesh = shadow

func _add_floor_collision(dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "SimplifiedFloorCollision"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(dimensions.x, maxf(dimensions.y, minimum_collision_thickness), dimensions.z)
	collision.shape = shape
	collision.position.y = shape.size.y * 0.5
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
