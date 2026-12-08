extends SceneTree

const SCENES := [
	"res://assets/trees.glb",
	"res://assets/old_tree_with_three_trunks.glb",
	"res://assets/tree_with_ferns_and_moss.glb",
	"res://assets/big-banyan-tree-3d-model-free/source/azx2.glb",
	"res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend",
]

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	var height_shape := HeightMapShape3D.new()
	for property in height_shape.get_property_list():
		if property.name in ["map_width", "map_depth", "map_data", "cell_size"]:
			print("HEIGHTMAP_PROPERTY %s TYPE %s" % [property.name, type_string(property.type)])
	for path in SCENES:
		var packed := load(path) as PackedScene
		if packed == null:
			push_warning("Unavailable environment scene: " + path)
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		var meshes: Array[MeshInstance3D] = []
		_collect(instance, meshes)
		var bounds := AABB()
		var first := true
		for mesh in meshes:
			var transformed := _transform_bounds(mesh.get_aabb(), instance.global_transform.affine_inverse() * mesh.global_transform)
			bounds = transformed if first else bounds.merge(transformed)
			first = false
		print("ENV_ASSET %s meshes=%d bounds=%s" % [path, meshes.size(), bounds])
		if path.ends_with("Hohenzollern_Castle.blend"):
			for castle_mesh in meshes:
				for surface_index in castle_mesh.mesh.get_surface_count():
					var castle_material: Material = castle_mesh.get_active_material(surface_index)
					print("CASTLE_MATERIAL class=%s name=%s" % [castle_material.get_class() if castle_material else "<none>", castle_material.resource_name if castle_material else "<none>"])
					if castle_material is StandardMaterial3D:
						print("CASTLE_ALBEDO color=%s texture=%s" % [castle_material.albedo_color, castle_material.albedo_texture.resource_path if castle_material.albedo_texture else "<none>"])
		if path.ends_with("trees.glb"):
			for variant_index in range(1, 8):
				var variant_name := "tree%d" % variant_index
				var variant := instance.find_child(variant_name, true, false)
				var variant_meshes: Array[MeshInstance3D] = []
				if variant != null:
					_collect(variant, variant_meshes)
				print("TREE_VARIANT %s exists=%s meshes=%d" % [variant_name, variant != null, variant_meshes.size()])
				for tree_mesh in variant_meshes:
					for surface_index in tree_mesh.mesh.get_surface_count():
						var material: Material = tree_mesh.get_active_material(surface_index)
						print("TREE_VARIANT_MATERIAL %s" % (material.resource_name if material != null else "<none>"))
		instance.queue_free()
		await process_frame
	quit()

func _collect(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect(child, result)

func _transform_bounds(bounds: AABB, transform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var point := transform * Vector3(x, y, z)
				result = AABB(point, Vector3.ZERO) if first else result.expand(point)
				first = false
	return result
