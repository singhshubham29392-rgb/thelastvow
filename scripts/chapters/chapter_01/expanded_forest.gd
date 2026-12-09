extends Node3D
## Distance-activated extension; terrain collision remains resident to prevent falls.
const Route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
const Clue = preload("res://scripts/interactables/forest_clue.gd")
const StalkerScene = preload("res://scenes/enemies/ForestStalker.tscn")
var chapter: Node3D
var chunks: Array[Node3D] = []
var _sample_timer := 0.0
var _tree_variants: Array[Array] = []
var _grass_mesh: Mesh
var _grass_relative := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var clues: Array[Area3D] = []
var active_chunks := 0
var optional_anchors: Array[Dictionary] = []

func build(level: Node3D) -> void:
	chapter = level
	_rng.seed = 704
	_extract_trees()
	_extract_grass()
	_build_trail(self, -112.0, Route.JOIN_Z)
	_build_navigation(-112.0, Route.JOIN_Z)
	var join := NavigationLink3D.new()
	join.name = "OriginalForestNavigationJoin"
	join.start_position = Vector3(0, chapter._terrain_height(0, -108), -108)
	join.end_position = Vector3(0, chapter._terrain_height(0, -130), -130)
	join.bidirectional = true
	add_child(join)
	for index in 15:
		_build_chunk(index)
		if index % 2 == 0:
			await get_tree().process_frame
	_build_outer_boundary()
	_build_cabin()
	_build_checkpoint()
	_add_clue("expanded_cabin_map", "keeper's map",
		"BLACKWOOD SERVICE TRAIL: The checkpoint is sealed. Follow the white trail marks to the drainage cut. The gate keeper took the castle key to the old survey shelter.",
		-220.0, 10.5)
	_add_clue("expanded_checkpoint_log", "evacuation log",
		"QUARANTINE BREACH. Do not enter Blackwood. The road is blocked. Take the marked forest detour. Keep your light low when it comes close.",
		-440.0, -6.0)
	_build_crossroads()
	_add_clue("expanded_crossroads", "four paths marker",
		"FOUR PATHS: The western trail returns toward the quarantine ditch. The eastern trail reaches the old survey line. Follow the broken white stones to the shelter.",
		-780.0, 8.0)
	_add_clue("expanded_key_trail", "keeper's last note",
		"I left the entrance key beneath the survey marker. Follow the stones beyond the shelter. If you hear running, break its sight and crouch behind the boulders.",
		-990.0, 6.0)
	_add_sign(-1075.0, 4.0, "SURVEY MARKER\nKEY CACHE ->")
	_add_sign(-1530.0, 4.0, "BLACKWOOD\nCASTLE ENTRANCE")
	_register_horror_anchors()
	_build_staged_chase_actors()
	_update_chunks()

func _build_staged_chase_actors() -> void:
	# These are separate, authored pursuers already resident at their setpiece
	# locations. Each stays dormant and hidden until Khushi enters its active
	# radius; no live zombie is moved or recycled behind the player.
	var setpieces := [
		{"id": "cabin", "z": -275.0, "side": -1.0},
		{"id": "checkpoint", "z": -600.0, "side": 1.0},
		{"id": "crossroads", "z": -950.0, "side": -1.0},
		{"id": "key_search", "z": -1260.0, "side": 1.0},
		{"id": "deep_forest", "z": -1400.0, "side": -1.0},
		{"id": "castle_approach", "z": -1560.0, "side": 1.0},
	]
	for index in setpieces.size():
		var entry: Dictionary = setpieces[index]
		var z := float(entry.z)
		var center := Route.trail_x(z, Callable(chapter, "_road_center_x"))
		var x := center + float(entry.side) * 8.0
		var stalker := StalkerScene.instantiate() as ForestStalker
		stalker.name = "ForestPursuer_%02d_%s" % [index + 1, str(entry.id)]
		stalker.position = Vector3(x, chapter._terrain_height(x, z) + 0.04, z)
		# The key-search pursuer opens with attack 01 and the final castle pursuer
		# opens with attack 02, so the full story route exercises both clips.
		stalker.configure_encounter_number(1 if index == 5 else 0)
		stalker.configure(chapter.player, [
			Vector3(center + float(entry.side) * 5.0, chapter._terrain_height(center + float(entry.side) * 5.0, z + 6.0) + 0.04, z + 6.0),
			Vector3(center, chapter._terrain_height(center, z) + 0.04, z),
			Vector3(Route.trail_x(z - 12.0, Callable(chapter, "_road_center_x")), chapter._terrain_height(Route.trail_x(z - 12.0, Callable(chapter, "_road_center_x")), z - 12.0) + 0.04, z - 12.0),
		])
		add_child(stalker)
		var gate := chapter.get_node_or_null("CastleEntrance/BlackwoodCastleEntrance") as CastleEntranceGate
		if gate != null and not gate.gate_opened.is_connected(stalker.escape_for_chapter_transition):
			gate.gate_opened.connect(stalker.escape_for_chapter_transition)
	print("CHAPTER_01_STAGED_CHASERS count=%d positions=%s" % [setpieces.size(), str(setpieces.map(func(e: Dictionary): return e.id + "@" + str(e.z)))])

func _extract_trees() -> void:
	# Extract copies of all seven already imported lightweight tree variants.
	for variant_index in 7:
		var probe = chapter.TREE_WRAPPER.instantiate()
		probe.tree_node_name = "tree%d" % (variant_index + 1)
		probe.model_scale = 0.0034 if variant_index == 6 else 0.0042
		probe._ready()
		var meshes: Array[MeshInstance3D] = []
		chapter._collect_meshes(probe, meshes)
		var variant: Array[Dictionary] = []
		for mesh in meshes:
			variant.append({"mesh": chapter._mesh_with_active_materials(mesh, true, chapter.STYLIZED_TINT), "transform": chapter._relative_transform_to_root(probe, mesh)})
		_tree_variants.append(variant)
		probe.free()

func _extract_grass() -> void:
	var source = chapter.FOREST_GRASS_SCENE.instantiate()
	if source is NormalizedImportedAsset:
		source._ready()
	var mesh_nodes: Array[MeshInstance3D] = []
	chapter._collect_meshes(source, mesh_nodes)
	var selected: MeshInstance3D
	var smallest := 1 << 30
	for mesh_node in mesh_nodes:
		if mesh_node.mesh == null:
			continue
		var triangles := 0
		for surface_index in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface_index)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
		if triangles > 0 and triangles < smallest:
			smallest = triangles
			selected = mesh_node
	if selected != null:
		_grass_mesh = chapter._mesh_with_active_materials(selected, false, Color(0.66, 0.79, 0.61))
		_grass_relative = chapter._relative_transform_to_root(source, selected)
	print("EXPANDED_GRASS_SOURCE mesh=%s triangles=%d" % [selected.name if selected != null else "missing", smallest if selected != null else 0])
	source.free()

func _build_chunk(index: int) -> void:
	var top := Route.JOIN_Z - index * Route.CHUNK_LENGTH
	var bottom := top - Route.CHUNK_LENGTH
	var root := Node3D.new()
	root.name = "ForestExtension_%02d" % index
	root.position.z = (top + bottom) * 0.5
	add_child(root)
	chunks.append(root)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var samples := PackedFloat32Array()
	for iz in 41:
		for ix in 101:
			samples.append(chapter._terrain_height(-125.0 + ix * 2.5, bottom + iz * 2.5))
	for iz in 40:
		for ix in 100:
			var x := -125.0 + ix * 2.5
			var z := bottom + iz * 2.5
			var a := Vector3(x, samples[iz * 101 + ix], z - root.position.z)
			var b := Vector3(x + 2.5, samples[iz * 101 + ix + 1], z - root.position.z)
			var c := Vector3(x, samples[(iz + 1) * 101 + ix], z + 2.5 - root.position.z)
			var d := Vector3(x + 2.5, samples[(iz + 1) * 101 + ix + 1], z + 2.5 - root.position.z)
			for point in [a, c, b, b, c, d]:
				surface.set_uv(Vector2(point.x, point.z) / 8.0)
				surface.add_vertex(point)
	surface.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = surface.commit()
	ground.material_override = chapter.SOIL_MATERIAL
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ground)
	var body := StaticBody3D.new()
	body.name = "TerrainCollision_%02d" % chunks.size()
	body.position.z = root.position.z
	var collision := CollisionShape3D.new()
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = 101
	heightmap.map_depth = 41
	heightmap.map_data = samples
	collision.shape = heightmap
	collision.scale = Vector3(2.5, 1.0, 2.5)
	body.add_child(collision)
	add_child(body)
	_build_trail(root, top, bottom)
	var tree_body := StaticBody3D.new()
	tree_body.name = "TreeCollisions_%02d" % int((Route.JOIN_Z - top) / Route.CHUNK_LENGTH)
	var placements_by_variant: Array[Array] = []
	for variant_index in 7:
		placements_by_variant.append([])
	for i in 105:
		var z := _rng.randf_range(bottom, top)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x: float = chapter._road_center_x(z) + side * _rng.randf_range(13.0, 56.0)
		var trail_x: float = Route.trail_x(z, Callable(chapter, "_road_center_x"))
		if absf(x - trail_x) < 8.0:
			x = chapter._road_center_x(z) - side * _rng.randf_range(13.0, 56.0)
		var cabin_x: float = Route.trail_x(-220.0, Callable(chapter, "_road_center_x")) + 10.5
		if absf(z + 235.0) < 9.0 and absf(x - cabin_x) < 9.0:
			continue
		var chunk_index := int((Route.JOIN_Z - top) / Route.CHUNK_LENGTH)
		if chunk_index in [3, 7, 11, 14]:
			var branch_side := -1.0 if chunk_index % 2 == 0 else 1.0
			var branch_center := Route.trail_x(z, Callable(chapter, "_road_center_x")) + branch_side * (5.0 + 7.0 * sin(PI * clampf((top - z) / Route.CHUNK_LENGTH, 0.0, 1.0)))
			if absf(x - branch_center) < 5.0:
				continue
		var scale := _rng.randf_range(0.82, 1.16)
		var p := Vector3(x, chapter._terrain_height(x, z) - 0.28 * scale, z - root.position.z)
		var rotation := _rng.randf_range(-PI, PI)
		var variant_index := i % 7
		var transform := Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * scale), p)
		placements_by_variant[variant_index].append(transform)
		var trunk := CollisionShape3D.new()
		trunk.name = "ExtensionTreeTrunk_%02d_%03d" % [int((Route.JOIN_Z - top) / Route.CHUNK_LENGTH), i]
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.38
		cylinder.height = 5.0
		trunk.shape = cylinder
		trunk.position = p + Vector3.UP * (cylinder.height * scale * 0.5)
		trunk.rotation.y = rotation
		trunk.scale = Vector3.ONE * scale
		tree_body.add_child(trunk)
	for variant_index in 7:
		var placements: Array = placements_by_variant[variant_index]
		for data in _tree_variants[variant_index]:
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = data.mesh
			multimesh.instance_count = placements.size()
			for i in placements.size():
				multimesh.set_instance_transform(i, placements[i] * data.transform)
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = multimesh
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(batch)
	root.add_child(tree_body)
	_add_chunk_grass(root, top, bottom)
	# Real boulders provide occlusion and two-sided hiding/escape routes.
	for j in 4:
		var z := top - 15.0 - j * 23.0
		var x: float = chapter._road_center_x(z) + (9.0 if j % 2 == 0 else -9.0)
		var rock := load("res://scenes/environment/rocks/rock_11.tscn").instantiate() as Node3D
		rock.position = Vector3(x, chapter._terrain_height(x, z), z - root.position.z)
		rock.scale = Vector3.ONE * 1.7
		root.add_child(rock)
	if index in [3, 7, 11, 14]:
		_build_exploration_loop(root, top, bottom, -1.0 if index % 2 == 0 else 1.0)
	_build_navigation(top, bottom)

func _add_chunk_grass(root: Node3D, top: float, bottom: float) -> void:
	if _grass_mesh == null:
		return
	var cell_transforms: Array[Array] = []
	for cell_index in 16:
		cell_transforms.append([])
	for index in 2000:
		var z := _rng.randf_range(bottom + 1.0, top - 1.0)
		var x := _rng.randf_range(-119.0, 119.0)
		var road_distance := absf(x - Route.trail_x(z, Callable(chapter, "_road_center_x")))
		if road_distance < 0.6 and _rng.randf() < 0.9:
			continue
		if road_distance < 1.7 and _rng.randf() < 0.56:
			continue
		if road_distance < 2.8 and _rng.randf() < 0.22:
			continue
		var chunk_index := int((Route.JOIN_Z - top) / Route.CHUNK_LENGTH)
		if chunk_index in [3, 7, 11, 14]:
			var branch_side := -1.0 if chunk_index % 2 == 0 else 1.0
			var branch_x := Route.trail_x(z, Callable(chapter, "_road_center_x")) + branch_side * (5.0 + 31.0 * sin(PI * clampf((top - z) / Route.CHUNK_LENGTH, 0.0, 1.0)) )
			if absf(x - branch_x) < 0.65 and _rng.randf() < 0.9:
				continue
		if Vector2(x - chapter._car_position.x, z - chapter._car_position.z).length() < 3.0:
			continue
		if Vector2(x - chapter._key_position.x, z - chapter._key_position.z).length() < 3.6:
			continue
		if absf(z + 220.0) < 6.0 and absf(x - (Route.trail_x(-220.0, Callable(chapter, "_road_center_x")) + 10.5)) < 8.0:
			continue
		var scale := _rng.randf_range(0.62, 0.98)
		var height := _rng.randf_range(1.15, 1.48)
		var yaw := _rng.randf_range(-PI, PI)
		var pos := Vector3(x, chapter._terrain_height(x, z), z)
		var transform := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(scale, scale * height, scale)), pos)
		var cell_x := clampi(floori((x + 125.0) / 62.5), 0, 3)
		var cell_z := clampi(floori((z - bottom) / 25.0), 0, 3)
		(cell_transforms[cell_z * 4 + cell_x] as Array).append(transform)
	var chunk_index := int((Route.JOIN_Z - top) / Route.CHUNK_LENGTH)
	for cell_index in 16:
		var placements: Array[Transform3D] = []
		for placement_value in cell_transforms[cell_index]:
			placements.append(placement_value as Transform3D)
		if placements.is_empty():
			continue
		var cell_x := cell_index % 4
		var cell_z := int(cell_index / 4)
		var center_x := -125.0 + (float(cell_x) + 0.5) * 62.5
		var center_z := bottom + (float(cell_z) + 0.5) * 25.0
		var cell_origin := Vector3(center_x, 0.0, center_z)
		var grounded: Array[Transform3D] = chapter.call("_ground_single_mesh_placements", placements, _grass_mesh, _grass_relative, 0.015)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _grass_mesh
		multimesh.instance_count = grounded.size()
		for instance_index in grounded.size():
			var instance_transform: Transform3D = grounded[instance_index] * _grass_relative
			instance_transform.origin -= cell_origin
			instance_transform.origin.z += root.position.z
			multimesh.set_instance_transform(instance_index, instance_transform)
		var batch := MultiMeshInstance3D.new()
		batch.name = "ExtensionGrass_%02d_%02d" % [chunk_index, cell_index]
		batch.position = Vector3(center_x, 0.0, center_z - root.position.z)
		batch.multimesh = multimesh
		batch.custom_aabb = AABB(Vector3(-31.5, -2.0, -14.0), Vector3(63.0, 7.0, 28.0))
		batch.visibility_range_end = 48.0
		batch.visibility_range_end_margin = 6.0
		batch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)
		chapter._forest_grass_geometry.append(batch)

func _build_trail(root: Node3D, top: float, bottom: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 100:
		var z0 := lerpf(top, bottom, i / 100.0)
		var z1 := lerpf(top, bottom, (i + 1) / 100.0)
		var points: Array[Vector3] = []
		for pair in [Vector2(z0, -2.8), Vector2(z0, 2.8), Vector2(z1, -2.8), Vector2(z1, 2.8)]:
			var x: float = Route.trail_x(pair.x, Callable(chapter, "_road_center_x")) + pair.y
			points.append(Vector3(x, chapter._terrain_height(x, pair.x) + 0.045, pair.x - root.position.z))
		for idx in [0, 1, 2, 1, 3, 2]:
			surface.set_uv(Vector2(points[idx].x, points[idx].z) / 3.0)
			surface.add_vertex(points[idx])
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = chapter.ROAD_MUD_MATERIAL
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)

func _build_navigation(top: float, bottom: float) -> void:
	var region := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	var vertices := PackedVector3Array()
	for i in 50:
		var z0 := lerpf(top, bottom, i / 50.0)
		var z1 := lerpf(top, bottom, (i + 1) / 50.0)
		var base := vertices.size()
		for pair in [Vector2(z0, -10), Vector2(z1, -10), Vector2(z1, 10), Vector2(z0, 10)]:
			var x: float = Route.trail_x(pair.x, Callable(chapter, "_road_center_x")) + pair.y
			vertices.append(Vector3(x, chapter._terrain_height(x, pair.x) + 0.05, pair.x))
		mesh.add_polygon(PackedInt32Array([base, base + 1, base + 2, base + 3]))
	mesh.vertices = vertices
	region.navigation_mesh = mesh
	add_child(region)

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _build_cabin() -> void:
	var cabin := Node3D.new()
	cabin.name = "AbandonedSurveyCabin"
	var z := -220.0
	var x: float = Route.trail_x(z, Callable(chapter, "_road_center_x")) + 10.5
	cabin.position = Vector3(x, chapter._terrain_height(x, z), z)
	add_child(cabin)
	_build_cabin_connector(x, z + 4.0)
	var material := load("res://materials/blackwood_gate_stone.tres") as Material
	# Reuse the existing masonry material for a ruined survey hut with an open doorway.
	_box(cabin, Vector3(-3, 1.5, 0), Vector3(0.4, 3, 8), material)
	_box(cabin, Vector3(3, 1.5, 0), Vector3(0.4, 3, 8), material)
	_box(cabin, Vector3(0, 1.5, -4), Vector3(6, 3, 0.4), material)
	_box(cabin, Vector3(-2.1, 1.5, 4), Vector3(1.8, 3, 0.4), material)
	_box(cabin, Vector3(2.1, 1.5, 4), Vector3(1.8, 3, 0.4), material)
	_box(cabin, Vector3(0, 3.1, 0), Vector3(6.4, 0.25, 8.4), material)
	_add_sign(-210.0, 4.0, "SURVEY CABIN\nKEEPER'S MAP INSIDE")

func _build_cabin_connector(cabin_x: float, door_z: float) -> void:
	var mesh_tool := SurfaceTool.new()
	mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var start_z := -205.0
	var start_x: float = Route.trail_x(start_z, Callable(chapter, "_road_center_x")) - 2.0
	var previous := Vector3(start_x, chapter._terrain_height(start_x, start_z) + 0.05, start_z)
	for i in range(1, 25):
		var t := float(i) / 24.0
		var z := lerpf(start_z, door_z, t)
		# Follow the curving road center so this access path stays inside the
		# navigable shoulder instead of cutting across the raised ravine bank.
		var x := Route.trail_x(z, Callable(chapter, "_road_center_x")) + lerpf(-2.0, cabin_x - Route.trail_x(door_z, Callable(chapter, "_road_center_x")), t)
		var center := Vector3(x, chapter._terrain_height(x, z) + 0.05, z)
		var tangent := Vector3(center.x - previous.x, 0.0, center.z - previous.z).normalized()
		var side := Vector3(tangent.z, 0.0, -tangent.x) * 1.8
		var old_side := Vector3(tangent.z, 0.0, -tangent.x) * 1.8
		var a := previous - old_side
		var b := previous + old_side
		var c := center - side
		var d := center + side
		for point in [a, c, b, b, c, d]:
			mesh_tool.set_uv(Vector2(point.x, point.z) / 3.0)
			mesh_tool.add_vertex(point)
		previous = center
	mesh_tool.generate_normals()
	var path := MeshInstance3D.new()
	path.name = "SurveyCabinAccessTrail"
	path.mesh = mesh_tool.commit()
	path.material_override = chapter.ROAD_MUD_MATERIAL
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	path.visibility_range_end = 170.0
	add_child(path)

func _build_exploration_loop(root: Node3D, top: float, bottom: float, side_sign: float) -> void:
	# Optional narrow loop trails leave the main route, expose a short forest
	# clearing, and rejoin the trail. They add recoverable exploration, not locks.
	var anchor_z := (top + bottom) * 0.5
	var anchor_x := Route.trail_x(anchor_z, Callable(chapter, "_road_center_x")) + side_sign * 12.0
	var loop_index := int((Route.JOIN_Z - top) / Route.CHUNK_LENGTH)
	optional_anchors.append({"id": "optional_loop_%02d" % loop_index, "category": "wrong_turn", "position": Vector3(anchor_x, chapter._terrain_height(anchor_x, anchor_z) + 0.8, anchor_z), "radius": 11.0, "priority": 0.7})
	var mesh_tool := SurfaceTool.new()
	mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous_points: Array[Vector3] = []
	for i in 31:
		var t := float(i) / 30.0
		var z := lerpf(top - 12.0, top - 88.0, t)
		var offset := side_sign * (3.0 + 9.0 * sin(PI * t))
		var x := Route.trail_x(z, Callable(chapter, "_road_center_x")) + offset
		var center := Vector3(x, chapter._terrain_height(x, z) + 0.05, z - root.position.z)
		var before_z := maxf(bottom, z - 0.8)
		var after_z := minf(top, z + 0.8)
		var tangent := Vector3(Route.trail_x(before_z, Callable(chapter, "_road_center_x")) - Route.trail_x(after_z, Callable(chapter, "_road_center_x")), 0.0, after_z - before_z).normalized()
		var side := Vector3(tangent.z, 0.0, -tangent.x) * 1.5
		var point_a := center - side
		var point_b := center + side
		if not previous_points.is_empty():
			for point in [previous_points[0], point_a, previous_points[1], previous_points[1], point_a, point_b]:
				mesh_tool.set_uv(Vector2(point.x, point.z) / 3.0)
				mesh_tool.add_vertex(point)
		previous_points.clear()
		previous_points.append(point_a)
		previous_points.append(point_b)
	mesh_tool.generate_normals()
	var path := MeshInstance3D.new()
	path.name = "OptionalExplorationLoop"
	path.mesh = mesh_tool.commit()
	path.material_override = chapter.ROAD_MUD_MATERIAL
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(path)

func _build_checkpoint() -> void:
	_add_sign(-425.0, 4.0, "QUARANTINE BREACH\nDO NOT ENTER BLACKWOOD")
	_add_sign(-444.0, -4.0, "ROAD COLLAPSED\nFOREST DETOUR ->")
	var z := -450.0
	var x: float = chapter._road_center_x(z)
	var material := load("res://materials/blackwood_gate_stone.tres") as Material
	# Visible rubble blocks the road; the shoulder remains a physical detour.
	for side in [-1.0, 0.0, 1.0]:
		_box(self, Vector3(x + side * 1.8, chapter._terrain_height(x, z) + 1.2, z),
			Vector3(1.9, 2.4, 2.8), material)

func _build_crossroads() -> void:
	# A short four-way muddy junction offers a readable choice while keeping
	# the required route continuous. The clue is placed on the eastern spur.
	var z := -780.0
	var center_x: float = Route.trail_x(z, Callable(chapter, "_road_center_x"))
	var material := chapter.ROAD_MUD_MATERIAL as Material
	var mesh_tool := SurfaceTool.new()
	mesh_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arm in 2:
		var direction := -1.0 if arm == 0 else 1.0
		var previous_x := center_x + direction * 2.0
		var previous := Vector3(previous_x, chapter._terrain_height(previous_x, z) + 0.055, z)
		for index in 24:
			var t := float(index + 1) / 24.0
			var x := center_x + direction * lerpf(2.0, 12.0, t)
			var point := Vector3(x, chapter._terrain_height(x, z) + 0.055, z)
			for vertex in [previous + Vector3(0, 0, -2.7), point + Vector3(0, 0, -2.7), previous + Vector3(0, 0, 2.7), previous + Vector3(0, 0, 2.7), point + Vector3(0, 0, -2.7), point + Vector3(0, 0, 2.7)]:
				mesh_tool.set_uv(Vector2(vertex.x, vertex.z) / 3.0)
				mesh_tool.add_vertex(vertex)
			previous = point
	mesh_tool.generate_normals()
	var junction := MeshInstance3D.new()
	junction.name = "FourPathsCrossTrail"
	junction.mesh = mesh_tool.commit()
	junction.material_override = material
	junction.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(junction)
	_add_sign(-780.0, -3.5, "FOUR PATHS\nSURVEY LINE ->")
	_add_sign(-780.0, 3.5, "<- QUARANTINE DITCH")

func _add_sign(z: float, offset: float, text: String) -> void:
	var x: float = Route.trail_x(z, Callable(chapter, "_road_center_x")) + offset
	var sign_root := Node3D.new()
	sign_root.position = Vector3(x, chapter._terrain_height(x, z), z)
	add_child(sign_root)
	var material := load("res://materials/blackwood_gate_stone.tres") as Material
	# Trail signage is decorative guidance; give it no physics body so its posts
	# cannot become invisible blockers at the crossroads or along the road.
	_add_sign_mesh(sign_root, Vector3(0, 1.1, 0), Vector3(0.12, 2.2, 0.12), material)
	_add_sign_mesh(sign_root, Vector3(0, 1.6, 0), Vector3(2.5, 0.9, 0.12), material)
	var label := Label3D.new()
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.009
	label.position = Vector3(0, 1.6, 0.075)
	label.modulate = Color(0.9, 0.82, 0.55)
	label.visibility_range_end = 32.0
	sign_root.add_child(label)

func _add_sign_mesh(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> void:
	var visual := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	visual.mesh = box
	visual.position = position
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)

func _add_clue(flag: String, title: String, dialogue: String, z: float, offset: float) -> void:
	var clue := Clue.new()
	clue.name = flag
	clue.flag = flag
	clue.title = title
	clue.dialogue = dialogue
	clue.discovered.connect(func(_flag: String): chapter._update_story_objective())
	var x: float = Route.trail_x(z, Callable(chapter, "_road_center_x")) + offset
	clue.position = Vector3(x, chapter._terrain_height(x, z), z)
	add_child(clue)
	clues.append(clue)
	var label := Label3D.new()
	label.text = title.to_upper() + "\n[E / USE]"
	label.font_size = 32
	label.pixel_size = 0.01
	label.position.y = 1.2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 12.0
	clue.add_child(label)

func _process(delta: float) -> void:
	if not is_instance_valid(chapter):
		return
	_sample_timer -= delta
	if _sample_timer <= 0.0:
		_sample_timer = 0.5
		_update_chunks()

func _update_chunks() -> void:
	active_chunks = 0
	var range_m := 160.0 if SettingsManager.get_graphics_preset() == &"high" else 115.0
	var enemy_range := 145.0 if SettingsManager.get_graphics_preset() == &"high" else 105.0
	for child in get_children():
		if child is ForestStalker and child.name.begins_with("ForestPursuer_"):
			var pursuer := child as ForestStalker
			var near_player := pursuer.global_position.distance_to(chapter.player.global_position) <= enemy_range
			near_player = near_player or pursuer.is_in_active_pursuit()
			pursuer.process_mode = Node.PROCESS_MODE_INHERIT
			pursuer.set_far_simulation_enabled(near_player)
	for chunk in chunks:
		var active := absf(chapter.player.global_position.z - chunk.position.z) < range_m
		chunk.visible = active
		chunk.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		var tree_body := chunk.get_node_or_null("TreeCollisions_%02d" % chunks.find(chunk)) as StaticBody3D
		if tree_body != null:
			tree_body.collision_layer = 1 if active else 0
			tree_body.collision_mask = 1 if active else 0
		if active:
			active_chunks += 1

func _build_outer_boundary() -> void:
	# Continue the original map's side barriers and close the expanded far edge.
	var boundary := StaticBody3D.new()
	boundary.name = "ExpandedForestBoundary"
	boundary.collision_layer = 1
	boundary.collision_mask = 1
	add_child(boundary)
	var z := Route.JOIN_Z
	while z > Route.END_Z:
		var next_z := maxf(Route.END_Z, z - 50.0)
		var center_z := (z + next_z) * 0.5
		var length := z - next_z + 0.5
		for side in [-1.0, 1.0]:
			var x: float = float(side) * 123.7
			var wall := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(2.6, 16.0, length)
			wall.shape = shape
			wall.position = Vector3(x, chapter._terrain_height(x, center_z) + 6.0, center_z)
			boundary.add_child(wall)
			var visual := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = shape.size
			visual.mesh = mesh
			visual.position = wall.position
			visual.material_override = chapter.SOIL_MATERIAL
			boundary.add_child(visual)
		z = next_z
	var cap := CollisionShape3D.new()
	var cap_shape := BoxShape3D.new()
	cap_shape.size = Vector3(250.0, 16.0, 2.6)
	cap.shape = cap_shape
	cap.position = Vector3(0.0, chapter._terrain_height(0.0, Route.END_Z - 12.0) + 6.0, Route.END_Z - 12.0)
	boundary.add_child(cap)
	var end_visual := MeshInstance3D.new()
	var end_mesh := BoxMesh.new()
	end_mesh.size = cap_shape.size
	end_visual.mesh = end_mesh
	end_visual.position = cap.position
	end_visual.material_override = chapter.SOIL_MATERIAL
	boundary.add_child(end_visual)

func _register_horror_anchors() -> void:
	var anchors: Array[Dictionary] = optional_anchors.duplicate(true)
	for index in 45:
		var z := -160.0 - float(index) * 32.0
		if z <= Route.END_Z + 18.0:
			break
		var x := Route.trail_x(z, Callable(chapter, "_road_center_x"))
		var side := -1.0 if index % 2 == 0 else 1.0
		var category := "whisper_woods" if index % 4 == 0 else ("deep_forest" if index % 4 == 2 else "main_road")
		anchors.append({"id": "extension_%02d" % index, "category": category, "position": Vector3(x + side * 5.0, chapter._terrain_height(x + side * 5.0, z) + 0.8, z), "radius": 9.0, "priority": 0.55})
	for key in ["cabin", "quarantine", "crossroads", "key", "deep", "run"]:
		for area in Route.AREAS:
			if area.id == key:
				var z := float(area.z)
				var x := Route.trail_x(z, Callable(chapter, "_road_center_x"))
				anchors.append({"id": "area_%s" % key, "category": "castle_approach" if key == "run" else ("key_region" if key == "key" else "deep_forest"), "position": Vector3(x, chapter._terrain_height(x, z) + 0.8, z), "radius": 12.0, "priority": 0.75})
				break
	HorrorDirector.register_additional_anchors(anchors)
