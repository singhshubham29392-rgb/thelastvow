extends SceneTree

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	var scene := load("res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend") as PackedScene
	if scene == null:
		push_error("Castle source did not import as PackedScene")
		quit(1)
		return
	var root := scene.instantiate()
	var bounds := AABB()
	var first := true
	var mesh_count := 0
	var triangle_count := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and node.mesh:
			mesh_count += 1
			var material: Material = (node as MeshInstance3D).get_active_material(0) if node.mesh.get_surface_count() > 0 else null
			print("CASTLE_NODE name=%s visible=%s local=%s material=%s" % [node.name, str(node.visible), str(node.transform), material.get_class() if material else "none"])
			var mesh: Mesh = node.mesh
			for surface in mesh.get_surface_count():
				var arrays: Array = mesh.surface_get_arrays(surface)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				triangle_count += int(indices.size() / 3) if not indices.is_empty() else int(vertices.size() / 3)
			var local := (node as MeshInstance3D).transform * mesh.get_aabb()
			bounds = local if first else bounds.merge(local)
			first = false
		for child in node.get_children(): stack.append(child)
	print("CASTLE meshes=%d triangles=%d bounds=%s" % [mesh_count, triangle_count, str(bounds)])
	root.free()
	quit()
