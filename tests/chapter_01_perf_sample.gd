extends Node
## Graphical sample of Chapter 1 from the gameplay camera. Prints visible primitives,
## draw calls, and FPS. Requires a real renderer (not --headless).

var _last_process_ms := 0.0
var _last_physics_ms := 0.0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var chapter := (load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene).instantiate()
	add_child(chapter)
	await get_tree().create_timer(6.0).timeout
	_inspect_grass_candidates()
	var player := chapter.get_node("Player") as FirstPersonPlayer
	player.head.rotation.x = deg_to_rad(-6.0)
	var ahead_z: float = player.global_position.z - 24.0
	var ahead_x: float = chapter._road_center_x(ahead_z)
	player.rotation.y = atan2(-(ahead_x - player.global_position.x), -(ahead_z - player.global_position.z))
	await get_tree().create_timer(0.4).timeout
	var road := await _sample(90)
	print("PERF_ROAD_VIEW tris=%d draws=%d fps=%.1f" % [road.x, road.y, road.z])
	var gate_position: Vector3 = chapter.get_node("CastleEntrance").global_position
	player.global_position = Vector3(gate_position.x, chapter._terrain_height(gate_position.x, gate_position.z + 10.0) + 0.04, gate_position.z + 10.0)
	player.rotation.y = 0.0
	player.head.rotation.x = deg_to_rad(-4.0)
	await get_tree().create_timer(0.4).timeout
	var gate := await _sample(90)
	print("PERF_GATE_VIEW tris=%d draws=%d fps=%.1f" % [gate.x, gate.y, gate.z])
	print("PERF_VIEWPORT %s" % get_viewport().get_visible_rect().size)
	var rain := player.camera.get_node_or_null("MobileRain") as GPUParticles3D
	print("PERF_RAIN amount=%s" % (rain.amount if rain != null else -1))
	print("PERF_QUALITY %s detail_batches=%d" % [SettingsManager.get_graphics_preset(), chapter._detail_multimeshes.size()])
	print("PERF_MESH_NODES %d MULTIMESH_NODES %d" % [_count_nodes_of_type(chapter, MeshInstance3D), _count_nodes_of_type(chapter, MultiMeshInstance3D)])
	print("PERF_TREE_BATCHES %d TREE_INSTANCES %d DETAIL_INSTANCES %d" % [chapter._tree_multimeshes.size(), _sum_instances(chapter._tree_multimeshes), _sum_instances(chapter._detail_multimeshes)])
	print("PERF_MISSING_MATERIAL_SURFACES %d" % _count_missing_material_surfaces(chapter))
	var previous_preset := SettingsManager.get_graphics_preset()
	SettingsManager.apply_settings({"graphics_quality": "low"})
	print("PERF_LOW_RENDER_SCALE %.2f LOW_RAIN %d LOW_SHADOW_DISTANCE %.0f" % [get_viewport().scaling_3d_scale, rain.amount if rain != null else -1, chapter._moonlight.directional_shadow_max_distance])
	var mobile_low := await _sample(60)
	print("PERF_LOW_QUALITY_SAMPLE tris=%d draws=%d fps=%.1f" % [mobile_low.x, mobile_low.y, mobile_low.z])
	SettingsManager.apply_settings({"graphics_quality": "medium"})
	var mobile_medium := await _sample(60)
	print("PERF_MEDIUM_QUALITY_SAMPLE tris=%d draws=%d fps=%.1f" % [mobile_medium.x, mobile_medium.y, mobile_medium.z])
	SettingsManager.apply_settings({"graphics_quality": "high"})
	var mobile_high := await _sample(60)
	print("PERF_HIGH_QUALITY_SAMPLE tris=%d draws=%d fps=%.1f" % [mobile_high.x, mobile_high.y, mobile_high.z])
	print("PERF_HIGH_CPU_PROCESS_MS %.2f CPU_PHYSICS_MS %.2f TEXTURE_MEMORY_MB %.1f VIDEO_MEMORY_MB %.1f" % [_last_process_ms, _last_physics_ms, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	SettingsManager.apply_settings({"graphics_quality": str(previous_preset)})
	var ambience: AudioStreamPlayer = AudioManager.get_node_or_null("AmbiencePlayer")
	print("PERF_AMBIENCE playing=%s" % (ambience.playing if ambience != null else false))
	print("PERF_WIND %s" % AudioManager.has_node("AmbienceLayer_wind"))
	print("PERF_RAIN_AUDIO %s" % AudioManager.has_node("AmbienceLayer_heavy_rain"))
	player.velocity = Vector3(2.2, 0, 0)
	player._update_footsteps()
	var steps: AudioStreamPlayer = AudioManager.get_node_or_null("LoopingSfx_forest_footsteps")
	print("PERF_FOOTSTEPS_MOVING playing=%s" % (steps.playing if steps != null else false))
	player.velocity = Vector3.ZERO
	player._update_footsteps()
	print("PERF_FOOTSTEPS_STOPPED playing=%s" % (steps.playing if steps != null else false))
	print("PERF_SAMPLE_DONE")
	get_tree().quit()

func _inspect_grass_candidates() -> void:
	var packed := load("res://assets/low_poly_tree_scene_free.glb") as PackedScene
	if packed == null:
		print("GRASS_SOURCE_MISSING res://assets/low_poly_tree_scene_free.glb")
		return
	var source := packed.instantiate()
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(source, meshes)
	var seen: Dictionary = {}
	var candidate_count := 0
	print("GRASS_SOURCE_MESHES %d" % meshes.size())
	for mesh_node in meshes:
		var material := mesh_node.get_active_material(0) if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0 else null
		var material_name := material.resource_name if material != null else "MISSING"
		var texture_path := ""
		if material is StandardMaterial3D and (material as StandardMaterial3D).albedo_texture != null:
			texture_path = (material as StandardMaterial3D).albedo_texture.resource_path
		if mesh_node.mesh == null or not material_name.to_lower().contains("grass") or texture_path.to_lower().contains("blank") or texture_path.is_empty():
			continue
		var bounds := mesh_node.mesh.get_aabb()
		if maxf(bounds.size.x, bounds.size.z) > 2.0 or bounds.size.y > 2.0:
			continue
		var key := "%s:%s" % [str(mesh_node.mesh.get_instance_id()), material_name]
		if seen.has(key):
			continue
		seen[key] = true
		candidate_count += 1
		var triangle_count := 0
		for surface_index in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface_index)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangle_count += (indices.size() if not indices.is_empty() else vertices.size()) / 3
		print("GRASS_CANDIDATE node=%s tris=%d bounds=%s material=%s texture=%s mesh_id=%d" % [mesh_node.name, triangle_count, str(bounds.size), material_name, texture_path, mesh_node.mesh.get_instance_id()])
		if candidate_count >= 8:
			break
	source.free()
	_inspect_mossy_tree_ground_mesh()
	_inspect_stylized_trunk_bases()

func _inspect_mossy_tree_ground_mesh() -> void:
	for path in ["res://assets/tree_with_ferns_and_moss.glb", "res://assets/old_tree_with_three_trunks.glb"]:
		var packed := load(path) as PackedScene
		if packed == null:
			continue
		var root_node := packed.instantiate()
		var meshes: Array[MeshInstance3D] = []
		_collect_meshes(root_node, meshes)
		for mesh_node in meshes:
			if mesh_node.mesh == null:
				continue
			var bounds := _relative_mesh_bounds(root_node, mesh_node)
			if bounds.size.y < 0.8 and maxf(bounds.size.x, bounds.size.z) > 4.0:
				var material := mesh_node.get_active_material(0) if mesh_node.mesh.get_surface_count() > 0 else null
				print("TREE_GROUND_CANDIDATE source=%s node=%s bounds=%s material=%s" % [path, mesh_node.name, str(bounds.size), material.resource_name if material != null else "MISSING"])
		root_node.free()

func _inspect_stylized_trunk_bases() -> void:
	var packed := load("res://scenes/environment/trees/StylizedTree.tscn") as PackedScene
	if packed == null:
		return
	for tree_index in 7:
		var wrapper := packed.instantiate() as SingleTreeAsset
		wrapper.tree_node_name = "tree%d" % (tree_index + 1)
		wrapper.model_scale = 0.0042 if tree_index < 6 else 0.0034
		add_child(wrapper)
		var meshes: Array[MeshInstance3D] = []
		_collect_meshes(wrapper, meshes)
		var trunk_entries: Array[String] = []
		for mesh_node in meshes:
			var name_lower := mesh_node.name.to_lower()
			if name_lower.contains("trunk") or name_lower.contains("bark"):
				var bounds := _relative_mesh_bounds(wrapper, mesh_node)
				trunk_entries.append("%s:y%.3f..%.3f" % [mesh_node.name, bounds.position.y, bounds.end.y])
		print("TREE_TRUNK_BASE tree%d=%s" % [tree_index + 1, ",".join(trunk_entries)])
		wrapper.queue_free()

func _relative_mesh_bounds(root_node: Node3D, mesh_node: MeshInstance3D) -> AABB:
	var relative := root_node.global_transform.affine_inverse() * mesh_node.global_transform if root_node.is_inside_tree() else _relative_transform_to_root(root_node, mesh_node)
	var result := AABB()
	var first := true
	for x in [mesh_node.mesh.get_aabb().position.x, mesh_node.mesh.get_aabb().end.x]:
		for y in [mesh_node.mesh.get_aabb().position.y, mesh_node.mesh.get_aabb().end.y]:
			for z in [mesh_node.mesh.get_aabb().position.z, mesh_node.mesh.get_aabb().end.z]:
				var point := relative * Vector3(x, y, z)
				if first:
					result = AABB(point, Vector3.ZERO)
					first = false
				else:
					result = result.expand(point)
	return result

func _relative_transform_to_root(root_node: Node, target: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current: Node = target
	while current != root_node and current != null:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result

func _collect_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		output.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, output)

func _sample(frames: int) -> Vector3:
	var tris := 0.0
	var draws := 0.0
	var fps := 0.0
	var process_ms := 0.0
	var physics_ms := 0.0
	for _i in frames:
		await get_tree().process_frame
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		fps += Performance.get_monitor(Performance.TIME_FPS)
		process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var count := float(frames)
	_last_process_ms = process_ms / count
	_last_physics_ms = physics_ms / count
	return Vector3(tris / count, draws / count, fps / count)

func _count_nodes_of_type(root_node: Node, node_type: Variant) -> int:
	var count := 1 if is_instance_of(root_node, node_type) else 0
	for child in root_node.get_children():
		count += _count_nodes_of_type(child, node_type)
	return count

func _sum_instances(multimeshes: Array[MultiMesh]) -> int:
	var result := 0
	for multimesh in multimeshes:
		if multimesh != null:
			result += multimesh.instance_count
	return result

func _sum_visible_instances(multimeshes: Array[MultiMesh]) -> int:
	var result := 0
	for multimesh in multimeshes:
		if multimesh != null:
			result += multimesh.visible_instance_count if multimesh.visible_instance_count >= 0 else multimesh.instance_count
	return result

func _count_missing_material_surfaces(node: Node) -> int:
	var count := 0
	var mesh: Mesh
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	if mesh != null:
		for surface_index in mesh.get_surface_count():
			var material: Material
			if node is MeshInstance3D:
				material = (node as MeshInstance3D).get_active_material(surface_index)
			else:
				material = mesh.surface_get_material(surface_index)
			if material == null:
				print("PERF_MISSING_MATERIAL path=%s surface=%d" % [node.get_path(), surface_index])
				count += 1
	for child in node.get_children():
		count += _count_missing_material_surfaces(child)
	return count
