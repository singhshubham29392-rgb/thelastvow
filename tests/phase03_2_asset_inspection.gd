extends SceneTree
## Read-only inventory of imported geometry useful to Phase 03.2 environment/viewmodel work.

const INSPECT := {
	"tree_bundle": "res://assets/trees.glb",
	"fern_moss_tree": "res://assets/tree_with_ferns_and_moss.glb",
	"castle": "res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend",
	"first_person_arms": "res://assets/psx-first-person-arms-free-game-assets/arms_rig.glb",
	"low_poly_tree_demo": "res://assets/low_poly_tree_scene_free.glb",
	"road_grass_mud_puddles": "res://assets/Grass,+Mud,+and+Puddles.gltf",
	"spruce_cycles": "res://assets/Spruce+Cycles.fbx",
	"macedonian_pine": "res://assets/conifer_macedonian_pine.fbx",
	"castle_key": "res://assets/Key.fbx",
	"old_three_trunk_tree": "res://assets/old_tree_with_three_trunks.glb",
	"pohutukawa_tree": "res://assets/pohutukawa_tree_at_waiake_beach_-_rescan.glb",
	"banyan_tree": "res://assets/big-banyan-tree-3d-model-free/source/azx2.glb",
}

var _seen_mesh_signatures: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for key in INSPECT:
		var path: String = INSPECT[key]
		var packed := load(path) as PackedScene
		if packed == null:
			print("ASSET_INSPECT missing key=%s path=%s" % [key, path])
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		print("ASSET_INSPECT_BEGIN key=%s path=%s" % [key, path])
		_print_nodes(instance, key)
		instance.queue_free()
		await process_frame
	print("PHASE03_2_ASSET_INSPECTION_DONE")
	quit()

func _print_nodes(node: Node, key: String) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var triangles := 0
		if mesh_node.mesh != null:
			for surface_index in mesh_node.mesh.get_surface_count():
				var arrays := mesh_node.mesh.surface_get_arrays(surface_index)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
		var materials: Array[String] = []
		if mesh_node.mesh != null:
			for surface_index in mesh_node.mesh.get_surface_count():
				var material := mesh_node.get_active_material(surface_index)
				var material_description := "none" if material == null else "%s:%s" % [material.get_class(), material.resource_name]
				if material is StandardMaterial3D:
					var standard := material as StandardMaterial3D
					material_description += ":albedo=%s:alpha=%s" % [standard.albedo_texture.resource_path if standard.albedo_texture != null else "none", str(standard.transparency)]
				materials.append(material_description)
		var signature := "%s:%d:%s:%s" % [key, triangles, str(mesh_node.get_aabb().size.snapped(Vector3.ONE * 0.01)), ",".join(materials)]
		if not _seen_mesh_signatures.has(signature):
			_seen_mesh_signatures[signature] = true
			print("ASSET_MESH key=%s node=%s bounds=%s tris=%d materials=%s" % [key, str(mesh_node.get_path()), str(mesh_node.get_aabb().size), triangles, ",".join(materials)])
	if node is Skeleton3D:
		var skeleton := node as Skeleton3D
		print("ASSET_SKELETON key=%s node=%s bones=%d" % [key, str(skeleton.get_path()), skeleton.get_bone_count()])
	if node is AnimationPlayer:
		var animation_player := node as AnimationPlayer
		print("ASSET_ANIMATIONS key=%s node=%s clips=%s" % [key, str(animation_player.get_path()), ",".join(animation_player.get_animation_list())])
	for child in node.get_children():
		_print_nodes(child, key)
