extends Node3D
## Focused visual capture of the seven production tree variants on flat and sloped soil.

const TREE_SCENE := preload("res://scenes/environment/trees/StylizedTree.tscn")
const TREE_SCALES := [0.0042, 0.0042, 0.0042, 0.0042, 0.0042, 0.0042, 0.0034]

var _tree: SingleTreeAsset
var _ground: MeshInstance3D
var _ground_reference: MeshInstance3D
var _camera: Camera3D

func _ready() -> void:
	_build_capture_rig()
	await get_tree().process_frame
	var failed := false
	for slope in [false, true]:
		for tree_index in 7:
			if _tree != null:
				_tree.queue_free()
				await get_tree().process_frame
			_tree = TREE_SCENE.instantiate() as SingleTreeAsset
			_tree.tree_node_name = "tree%d" % (tree_index + 1)
			_tree.model_scale = TREE_SCALES[tree_index]
			add_child(_tree)
			await get_tree().process_frame
			var trunk_base := _trunk_base_y(_tree)
			var root_scale := 1.0
			var sample_radius := maxf(0.35, 0.42 * root_scale)
			var ground_low := _terrain_y(0.0, slope)
			for offset in [Vector2(sample_radius, 0), Vector2(-sample_radius, 0), Vector2(0, sample_radius), Vector2(0, -sample_radius)]:
				ground_low = minf(ground_low, _terrain_y(offset.x, slope))
			_tree.position.y = ground_low - 0.30 * root_scale - trunk_base * root_scale
			_rebuild_ground(slope)
			var target := Vector3(0.0, ground_low + 0.05, 0.0)
			_camera.position = Vector3(2.4, ground_low + 0.8, 5.0)
			_camera.look_at(target, Vector3.UP)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var mode := "slope" if slope else "flat"
			var path := "res://tests/tree_base_tree%d_%s.png" % [tree_index + 1, mode]
			var error := get_viewport().get_texture().get_image().save_png(path)
			var actual_trunk_base := trunk_base + _tree.position.y
			var sink := ground_low - actual_trunk_base
			print("TREE_BASE_CAPTURE tree%d mode=%s local_trunk_base=%.3f world_trunk_base=%.3f sampled_ground=%.3f sink=%.3f image=%s" % [tree_index + 1, mode, trunk_base, actual_trunk_base, ground_low, sink, path])
			failed = failed or error != OK or absf(sink - 0.30) > 0.001
			_tree.queue_free()
			_tree = null
			await get_tree().process_frame
	print("TREE_BASE_CAPTURE_RESULT %s" % ("FAIL" if failed else "PASS"))
	get_tree().quit(1 if failed else 0)

func _build_capture_rig() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.045, 0.055)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.58, 0.62, 0.68)
	environment.ambient_light_energy = 0.8
	world.environment = environment
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	key.light_energy = 1.2
	add_child(key)
	_ground = MeshInstance3D.new()
	_ground.name = "CaptureSoil"
	_ground.material_override = StandardMaterial3D.new()
	(_ground.material_override as StandardMaterial3D).albedo_color = Color(0.32, 0.24, 0.16)
	(_ground.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(_ground.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_ground)
	_ground_reference = MeshInstance3D.new()
	_ground_reference.name = "SoilHeightReference"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.75
	ring.rings = 32
	ring.ring_segments = 8
	_ground_reference.mesh = ring
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = Color(0.74, 0.62, 0.22, 0.9)
	_ground_reference.material_override = ring_material
	add_child(_ground_reference)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 3.2
	_camera.current = true
	add_child(_camera)

func _rebuild_ground(slope: bool) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(50.0, 50.0)
	_ground.mesh = mesh
	_ground.position = Vector3.ZERO
	_ground.rotation.z = atan(0.12) if slope else 0.0
	_ground_reference.position = Vector3(0.0, _terrain_y(0.0, slope), 0.0)
	_ground_reference.rotation.z = atan(0.12) if slope else 0.0

func _terrain_y(x: float, slope: bool) -> float:
	return 0.12 * x if slope else 0.0

func _trunk_base_y(root: Node3D) -> float:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	var lowest := INF
	for mesh_node in meshes:
		var name_lower := mesh_node.name.to_lower()
		if mesh_node.mesh == null or (not name_lower.contains("bark") and not name_lower.contains("trunk")):
			continue
		var relative := root.global_transform.affine_inverse() * mesh_node.global_transform
		var bounds := _mesh_bounds_with_transform(mesh_node.mesh.get_aabb(), relative)
		var trunk_center := bounds.get_center()
		var central_radius := maxf(0.12, minf(bounds.size.x, bounds.size.z) * 0.10)
		for surface_index in mesh_node.mesh.get_surface_count():
			var vertices: PackedVector3Array = mesh_node.mesh.surface_get_arrays(surface_index)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := relative * vertex
				if Vector2(point.x - trunk_center.x, point.z - trunk_center.z).length() <= central_radius:
					lowest = minf(lowest, point.y)
	return 0.0 if not is_finite(lowest) else lowest

func _mesh_bounds_with_transform(bounds: AABB, transform: Transform3D) -> AABB:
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

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)
