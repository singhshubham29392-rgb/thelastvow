extends SceneTree

const ASSETS := [
	"res://assets/Car_Free_01/Car_Free_01/Car_Free_01.fbx",
	"res://assets/trees.glb",
	"res://assets/low_poly_tree_scene_free.glb",
	"res://assets/tree_with_ferns_and_moss.glb",
	"res://assets/70_stylized_rocks.glb",
	"res://assets/barren_soil.glb",
	"res://assets/mud_material.glb",
	"res://assets/gravel_road.glb",
	"res://assets/grass.glb",
	"res://assets/grass_patches.glb",
	"res://assets/real_bush/scene.gltf",
]

func _initialize() -> void:
	call_deferred("_inspect_all")

func _inspect_all() -> void:
	for asset_path in ASSETS:
		print("ASSET ", asset_path)
		var packed := load(asset_path) as PackedScene
		if packed == null:
			push_error("Not a PackedScene: " + asset_path)
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		var meshes: Array[MeshInstance3D] = []
		_collect_meshes(instance, meshes)
		var summary := {"min": Vector3(INF, INF, INF), "max": Vector3(-INF, -INF, -INF)}
		var materials: Dictionary = {}
		for mesh_instance in meshes:
			var bounds := _world_bounds(mesh_instance.get_aabb(), mesh_instance.global_transform)
			summary["min"] = summary["min"].min(bounds.position)
			summary["max"] = summary["max"].max(bounds.end)
			for surface_index in mesh_instance.mesh.get_surface_count():
				var material: Material = mesh_instance.get_active_material(surface_index)
				if material == null:
					materials["<none>"] = true
				elif material is StandardMaterial3D:
					var texture_path: String = material.albedo_texture.resource_path if material.albedo_texture else "-"
					var normal_path: String = material.normal_texture.resource_path if material.normal_enabled and material.normal_texture else "-"
					var roughness_path: String = material.roughness_texture.resource_path if material.roughness_texture else "-"
					var alpha_mode: int = material.transparency
					materials["%s|alb=%s|normal=%s|roughmap=%s|alpha=%s|rough=%.2f|metal=%.2f" % [material.resource_name, texture_path, normal_path, roughness_path, alpha_mode, material.roughness, material.metallic]] = true
				else:
					materials[material.get_class() + ":" + material.resource_name] = true
		print("ROOT pos=%s rot=%s scale=%s meshes=%d extents=%s" % [instance.position, instance.rotation_degrees, instance.scale, meshes.size(), summary["max"] - summary["min"]])
		print("MATERIALS count=%d sample=%s" % [materials.size(), materials.keys().slice(0, mini(8, materials.size()))])
		if asset_path.ends_with("70_stylized_rocks.glb") or asset_path.ends_with("Car_Free_01.fbx") or asset_path.ends_with("trees.glb") or asset_path.ends_with("tree_with_ferns_and_moss.glb") or asset_path.ends_with("barren_soil.glb") or asset_path.ends_with("mud_material.glb") or asset_path.ends_with("gravel_road.glb") or asset_path.ends_with("grass.glb") or asset_path.ends_with("grass_patches.glb") or asset_path.ends_with("real_bush/scene.gltf"):
			for mesh_instance in meshes:
				var bounds := _world_bounds(mesh_instance.get_aabb(), mesh_instance.global_transform)
				if asset_path.ends_with("70_stylized_rocks.glb"):
					print("PART %s size=%s" % [mesh_instance.name, bounds.size])
				elif asset_path.ends_with("trees.glb") or asset_path.ends_with("Car_Free_01.fbx"):
					print("PART %s bounds=%s size=%s uv=%s" % [str(instance.get_path_to(mesh_instance)), bounds, bounds.size, _has_uv(mesh_instance.mesh)])
				else:
					print("PART %s pos=%s size=%s" % [str(instance.get_path_to(mesh_instance)), mesh_instance.global_position, bounds.size])
		instance.queue_free()
		await process_frame
	quit()

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func _world_bounds(bounds: AABB, transform: Transform3D) -> AABB:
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

func _has_uv(mesh: Mesh) -> bool:
	for surface_index in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface_index)
		if arrays.size() > Mesh.ARRAY_TEX_UV and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			return not arrays[Mesh.ARRAY_TEX_UV].is_empty()
	return false
