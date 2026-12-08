extends SceneTree

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	for asset_path in ["res://assets/bab.fbx", "res://assets/Key.fbx", "res://assets/gate_fbx/gate_fbx.fbx"]:
		print("ASSET ", asset_path)
		var packed := load(asset_path) as PackedScene
		if packed == null:
			push_error("Could not load PackedScene: " + asset_path)
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		_print_tree(instance, "")
		instance.queue_free()
		await process_frame
	quit()

func _print_tree(node: Node, prefix: String) -> void:
	var line := "%s%s [%s]" % [prefix, node.name, node.get_class()]
	if node is Node3D:
		line += " pos=%s rot=%s scale=%s" % [node.position, node.rotation_degrees, node.scale]
	if node is MeshInstance3D:
		if node.mesh:
			var local_bounds := _transformed_bounds(node.mesh.get_aabb(), node.transform)
			line += " mesh=%s bounds=%s surfaces=%d" % [node.mesh.resource_name, local_bounds, node.mesh.get_surface_count()]
			for surface_index in node.mesh.get_surface_count():
				var material: Material = node.get_active_material(surface_index)
				line += " material[%d]=%s:%s" % [surface_index, material.get_class() if material else "<none>", material.resource_name if material else "<none>"]
				if material is StandardMaterial3D:
					line += " albedo=%s texture=%s" % [material.albedo_color, material.albedo_texture.resource_path if material.albedo_texture else "<none>"]
	print(line)
	for child in node.get_children():
		_print_tree(child, prefix + "  ")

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
