extends Node3D
## Chapter 1 outdoor level. Terrain is a low-resolution collidable mesh; foliage uses
## MultiMesh batches and the road follows the same height field.

const WORLD_HALF := 125.0
const TERRAIN_CELLS := 100
const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const CAR_SCENE := preload("res://scenes/environment/vehicles/Car_Free_01.tscn")
const FLASHLIGHT_PICKUP := preload("res://scenes/interactables/FlashlightPickup.tscn")
const KEY_PICKUP := preload("res://scenes/interactables/CastleKeyPickup.tscn")
const MEDICAL_KIT_PICKUP := preload("res://scenes/interactables/MedicalKitPickup.tscn")
const CASTLE_GATE := preload("res://scenes/interactables/CastleEntranceGate.tscn")
const TREE_WRAPPER := preload("res://scenes/environment/trees/StylizedTree.tscn")
const BUSH_SCENE := preload("res://scenes/environment/foliage/RealBush.tscn")
const GRASS_SCENE := preload("res://scenes/environment/foliage/GrassPatches.tscn")
const GRASS_CLUMP_SCENE := preload("res://scenes/environment/foliage/GrassClump.tscn")
const SOIL_MATERIAL := preload("res://materials/terrain_barren_soil.tres")
const MUD_MATERIAL := preload("res://materials/terrain_mud.tres")
const GRAVEL_TEXTURE: Texture2D = preload("res://assets/gravel_road_0.jpg")
const TREE_SOURCES := [
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree1", "scale": 0.0032, "count": 90},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree2", "scale": 0.0032, "count": 45},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree3", "scale": 0.0032, "count": 40},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree4", "scale": 0.0032, "count": 35},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree5", "scale": 0.0032, "count": 35},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree6", "scale": 0.0032, "count": 30},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree7", "scale": 0.0032, "count": 25},
	{"path": "res://assets/old_tree_with_three_trunks.glb", "node": "", "height": 8.0, "instance_scale": 0.65, "count": 15},
	{"path": "res://assets/tree_with_ferns_and_moss.glb", "node": "", "height": 5.8, "instance_scale": 0.58, "count": 65},
]

@onready var generated: Node3D = $GeneratedEnvironment
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var player: FirstPersonPlayer = $Player
@onready var pickup_root: Node3D = $Pickups
@onready var gate_anchor: Node3D = $CastleEntrance

var _height_noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _car_position := Vector3.ZERO
var _key_position := Vector3.ZERO
var _gate_position := Vector3.ZERO
var _ambient_event_timer: Timer
var _current_objective := ""

func _enter_tree() -> void:
	GameManager.start_new_game()

func _ready() -> void:
	_rng.seed = 734212
	_height_noise.seed = 134791
	_height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_height_noise.frequency = 0.013
	_height_noise.fractal_octaves = 4
	_height_noise.fractal_gain = 0.48
	_build_night_environment()
	_build_terrain()
	_build_road()
	_place_story_props()
	await _build_forest()
	_scatter_rocks()
	_add_mud_patches()
	_setup_ambience()
	_update_story_objective()
	AudioManager.play_ambience("night_ambience", 1.7)
	AudioManager.play_ambience_layer("wind", "Ambience", -18.0, 2.2)

func _process(_delta: float) -> void:
	_update_story_objective()

func _update_story_objective() -> void:
	var objective: String
	if not GameManager.has_item("flashlight"):
		objective = "Search the wreck for a flashlight."
	elif not GameManager.has_item("medical_kit"):
		objective = "Search the wreck for a medical kit."
	elif not GameManager.has_item("castle_key"):
		objective = "Find the castle key near the wreck."
	elif player.global_position.distance_to(_gate_position) >= 38.0:
		objective = "Follow the old road to Blackwood Castle."
	else:
		objective = "Unlock the Blackwood entrance and cross the gate."
	_set_objective(objective)

func _build_night_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.012, 0.02, 0.035)
	sky_material.sky_horizon_color = Color(0.045, 0.059, 0.074)
	sky_material.ground_bottom_color = Color(0.008, 0.012, 0.018)
	sky_material.ground_horizon_color = Color(0.035, 0.045, 0.058)
	sky_material.sun_angle_max = 4.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.24, 0.29, 0.37)
	environment.ambient_light_energy = 0.48
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.11, 0.15, 0.20)
	environment.fog_density = 0.0055
	environment.fog_sun_scatter = 0.04
	world_environment.environment = environment
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-37, -24, 0)
	moon.light_color = Color(0.56, 0.65, 0.82)
	moon.light_energy = 0.62
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 72.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(moon)

func _terrain_height(x: float, z: float) -> float:
	var broad := _height_noise.get_noise_2d(x, z) * 3.0
	var ridge := sin(x * 0.035 + z * 0.012) * 0.72 + sin(z * 0.047 - x * 0.018) * 0.43
	var road_distance := absf(x - _road_center_x(z))
	var ditch := exp(-pow((road_distance - 4.5) / 1.1, 2.0)) * 0.48
	var road_cut := (1.0 - smoothstep(2.0, 4.5, road_distance)) * 0.4
	return broad + ridge - ditch - road_cut

func _road_center_x(z: float) -> float:
	var travel := 112.0 - z
	var winding := 54.0 * sin(travel * 0.046) + 8.5 * sin(travel * 0.118)
	if z < -70.0:
		winding *= smoothstep(-111.0, -70.0, z)
	return winding

func _build_terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := WORLD_HALF * 2.0 / float(TERRAIN_CELLS)
	var height_samples := PackedFloat32Array()
	for iz in TERRAIN_CELLS + 1:
		for ix in TERRAIN_CELLS + 1:
			var sample_x := -WORLD_HALF + float(ix) * step
			var sample_z := -WORLD_HALF + float(iz) * step
			height_samples.append(_terrain_height(sample_x, sample_z))
	for iz in TERRAIN_CELLS:
		for ix in TERRAIN_CELLS:
			var x0 := -WORLD_HALF + float(ix) * step
			var x1 := x0 + step
			var z0 := -WORLD_HALF + float(iz) * step
			var z1 := z0 + step
			var row := iz * (TERRAIN_CELLS + 1)
			var a := Vector3(x0, height_samples[row + ix], z0)
			var b := Vector3(x1, height_samples[row + ix + 1], z0)
			var c := Vector3(x0, height_samples[row + TERRAIN_CELLS + 1 + ix], z1)
			var d := Vector3(x1, height_samples[row + TERRAIN_CELLS + 2 + ix], z1)
			_add_vertex(surface, a, Vector2(float(ix) / TERRAIN_CELLS, float(iz) / TERRAIN_CELLS))
			_add_vertex(surface, c, Vector2(float(ix) / TERRAIN_CELLS, float(iz + 1) / TERRAIN_CELLS))
			_add_vertex(surface, b, Vector2(float(ix + 1) / TERRAIN_CELLS, float(iz) / TERRAIN_CELLS))
			_add_vertex(surface, b, Vector2(float(ix + 1) / TERRAIN_CELLS, float(iz) / TERRAIN_CELLS))
			_add_vertex(surface, c, Vector2(float(ix) / TERRAIN_CELLS, float(iz + 1) / TERRAIN_CELLS))
			_add_vertex(surface, d, Vector2(float(ix + 1) / TERRAIN_CELLS, float(iz + 1) / TERRAIN_CELLS))
	surface.generate_normals()
	var terrain_mesh := surface.commit()
	var soil := SOIL_MATERIAL.duplicate() as StandardMaterial3D
	soil.uv1_scale = Vector3(56, 56, 1)
	soil.cull_mode = BaseMaterial3D.CULL_DISABLED
	var terrain_visual := MeshInstance3D.new()
	terrain_visual.name = "UnevenForestSoil"
	terrain_visual.mesh = terrain_mesh
	terrain_visual.material_override = soil
	terrain_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	generated.add_child(terrain_visual)
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TerrainCollision"
	var collision := CollisionShape3D.new()
	var height_map := HeightMapShape3D.new()
	height_map.map_width = TERRAIN_CELLS + 1
	height_map.map_depth = TERRAIN_CELLS + 1
	height_map.map_data = height_samples
	collision.shape = height_map
	collision.scale = Vector3(step, 1.0, step)
	terrain_body.add_child(collision)
	generated.add_child(terrain_body)

func _build_road() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sample_count := 190
	var centers: Array[Vector3] = []
	for i in sample_count + 1:
		var z := 112.0 - float(i) * 224.0 / sample_count
		var x := _road_center_x(z)
		var y := _terrain_height(x, z) + 0.095
		var center := Vector3(x, y, z)
		centers.append(center)
	var road_sides: Array[Vector3] = []
	for i in sample_count + 1:
		var previous := centers[maxi(i - 1, 0)]
		var next := centers[mini(i + 1, sample_count)]
		var tangent := (next - previous).normalized()
		road_sides.append(Vector3(tangent.z, 0, -tangent.x).normalized())
	for i in sample_count:
		var c0 := centers[i]
		var c1 := centers[i + 1]
		var half_width := 2.7
		var l0 := c0 - road_sides[i] * half_width
		var r0 := c0 + road_sides[i] * half_width
		var l1 := c1 - road_sides[i + 1] * half_width
		var r1 := c1 + road_sides[i + 1] * half_width
		l0.y = _terrain_height(l0.x, l0.z) + 0.105
		r0.y = _terrain_height(r0.x, r0.z) + 0.105
		l1.y = _terrain_height(l1.x, l1.z) + 0.105
		r1.y = _terrain_height(r1.x, r1.z) + 0.105
		var u0 := float(i) * 224.0 / sample_count / 5.4
		var u1 := float(i + 1) * 224.0 / sample_count / 5.4
		_add_vertex(surface, l0, Vector2(0, u0))
		_add_vertex(surface, l1, Vector2(0, u1))
		_add_vertex(surface, r0, Vector2(1, u0))
		_add_vertex(surface, r0, Vector2(1, u0))
		_add_vertex(surface, l1, Vector2(0, u1))
		_add_vertex(surface, r1, Vector2(1, u1))
	surface.generate_normals()
	var road_material := StandardMaterial3D.new()
	road_material.albedo_texture = GRAVEL_TEXTURE
	road_material.roughness = 0.98
	road_material.uv1_scale = Vector3(1, 1, 1)
	road_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var road := MeshInstance3D.new()
	road.name = "WindingGravelRoad"
	road.mesh = surface.commit()
	road.material_override = road_material
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	generated.add_child(road)
	_build_tire_marks()

func _build_tire_marks() -> void:
	var mark_material := MUD_MATERIAL.duplicate() as StandardMaterial3D
	mark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark_material.roughness = 1.0
	for track_side in [-1.0, 1.0]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var previous_left := Vector3.ZERO
		var previous_right := Vector3.ZERO
		for i in 21:
			var z := 108.0 - float(i) * 14.0 / 20.0
			var center_x: float = _road_center_x(z) + float(track_side) * 0.56
			var tangent := Vector3(_road_center_x(z - 0.3) - _road_center_x(z + 0.3), 0.0, 1.0).normalized()
			var side := Vector3(tangent.z, 0.0, -tangent.x).normalized() * 0.075
			var left := Vector3(center_x - side.x, _terrain_height(center_x - side.x, z) + 0.018, z - side.z)
			var right := Vector3(center_x + side.x, _terrain_height(center_x + side.x, z) + 0.018, z + side.z)
			if i > 0:
				_add_vertex(surface, previous_left, Vector2(0, float(i - 1) / 6.0))
				_add_vertex(surface, left, Vector2(0, float(i) / 6.0))
				_add_vertex(surface, previous_right, Vector2(1, float(i - 1) / 6.0))
				_add_vertex(surface, previous_right, Vector2(1, float(i - 1) / 6.0))
				_add_vertex(surface, left, Vector2(0, float(i) / 6.0))
				_add_vertex(surface, right, Vector2(1, float(i) / 6.0))
			previous_left = left
			previous_right = right
		surface.generate_normals()
		var mark := MeshInstance3D.new()
		mark.name = "WornTireTrack_%s" % str(track_side)
		mark.mesh = surface.commit()
		mark.material_override = mark_material
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(mark)

func _add_vertex(surface: SurfaceTool, point: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(point)

func _place_story_props() -> void:
	var crash_z := 96.0
	var crash_x := _road_center_x(crash_z) + 3.5
	_car_position = Vector3(crash_x, _terrain_height(crash_x, crash_z), crash_z)
	var car := CAR_SCENE.instantiate()
	car.name = "ElenaCrashSiteCar"
	car.position = _car_position
	car.rotation.y = deg_to_rad(24.0)
	generated.add_child(car)
	var failing_light := OmniLight3D.new()
	failing_light.name = "DamagedTailLightGlow"
	failing_light.position = _car_position + Vector3(0.0, 0.62, 2.45)
	failing_light.light_color = Color(0.78, 0.12, 0.06)
	failing_light.light_energy = 0.52
	failing_light.omni_range = 4.8
	failing_light.shadow_enabled = false
	generated.add_child(failing_light)
	var start_z := 99.0
	var start_x := _road_center_x(start_z) + 1.8
	player.position = Vector3(start_x, _terrain_height(start_x, start_z) + 0.04, start_z)
	player.rotation.y = atan2(-(crash_x - start_x), -(crash_z - start_z))
	var flashlight := FLASHLIGHT_PICKUP.instantiate()
	flashlight.name = "FlashlightByWreck"
	flashlight.position = _car_position + Vector3(0.0, 0.5, 0.0)
	pickup_root.add_child(flashlight)
	var medkit := MEDICAL_KIT_PICKUP.instantiate()
	medkit.name = "MedicalKitBesideWreck"
	var medkit_x := crash_x + 4.1
	var medkit_z := crash_z + 1.5
	medkit.position = Vector3(medkit_x, _terrain_height(medkit_x, medkit_z), medkit_z)
	pickup_root.add_child(medkit)
	var key_z := crash_z + 2.8
	var key_x := crash_x - 3.7
	_key_position = Vector3(key_x, _terrain_height(key_x, key_z), key_z)
	var key := KEY_PICKUP.instantiate()
	key.name = "CastleKeyOnMossyRock"
	key.position = _key_position
	pickup_root.add_child(key)
	var gate_z := -111.0
	_gate_position = Vector3(_road_center_x(gate_z), _terrain_height(_road_center_x(gate_z), gate_z), gate_z)
	gate_anchor.position = _gate_position
	gate_anchor.rotation.y = 0.0
	var gate := CASTLE_GATE.instantiate()
	gate.name = "BlackwoodCastleEntrance"
	gate_anchor.add_child(gate)
	_build_gate_side_barriers()
	var castle_scene := load("res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend") as PackedScene
	if castle_scene != null:
		var distant_castle := castle_scene.instantiate() as Node3D
		distant_castle.name = "DistantBlackwoodCastleSilhouette"
		var castle_scale := 0.27
		distant_castle.scale = Vector3.ONE * castle_scale
		distant_castle.position = Vector3(
			_gate_position.x + 10.3 * castle_scale,
			_gate_position.y + 20.73978 * castle_scale,
			_gate_position.z - 64.0 - 6.26 * castle_scale
		)
		var silhouette_material := StandardMaterial3D.new()
		silhouette_material.albedo_color = Color(0.105, 0.125, 0.15, 1)
		silhouette_material.roughness = 1.0
		var silhouette_meshes: Array[MeshInstance3D] = []
		_collect_meshes(distant_castle, silhouette_meshes)
		for silhouette_mesh in silhouette_meshes:
			silhouette_mesh.material_override = silhouette_material
			silhouette_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(distant_castle)
	var roadside_pool := OmniLight3D.new()
	roadside_pool.name = "FaintWreckLightPool"
	roadside_pool.position = Vector3(crash_x, _car_position.y + 0.3, crash_z)
	roadside_pool.light_color = Color(0.42, 0.18, 0.14)
	roadside_pool.light_energy = 0.25
	roadside_pool.omni_range = 7.0
	roadside_pool.shadow_enabled = false
	generated.add_child(roadside_pool)

func _build_gate_side_barriers() -> void:
	# Scene-local collision panels and the original rock variants close the easy
	# shoulder bypasses while leaving the gate's 7.8 m entrance clear.
	var barrier_body := StaticBody3D.new()
	barrier_body.name = "CastleRoadsideBarrierCollision"
	barrier_body.collision_layer = 1
	barrier_body.collision_mask = 1
	generated.add_child(barrier_body)
	var rock_indices := [4, 11, 18, 27, 34, 42, 51, 63]
	for side in [-1.0, 1.0]:
		var barrier_side: float = float(side)
		for index in rock_indices.size():
			var x: float = barrier_side * (5.8 + float(index) * 3.35)
			var z: float = _gate_position.z + 3.0
			var y: float = _terrain_height(x, z)
			var rock_scene := load("res://scenes/environment/rocks/rock_%02d.tscn" % rock_indices[index]) as PackedScene
			if rock_scene != null:
				var rock := rock_scene.instantiate()
				rock.name = "CastleApproachBarrierRock_%s_%02d" % ["L" if barrier_side < 0.0 else "R", index]
				rock.position = Vector3(x, y, z)
				rock.rotation.y = float(index) * 0.61 + barrier_side * 0.27
				rock.scale = Vector3.ONE * 1.8
				generated.add_child(rock)
			var collision := CollisionShape3D.new()
			collision.name = "BarrierRockCollision_%s_%02d" % ["L" if barrier_side < 0.0 else "R", index]
			var shape := BoxShape3D.new()
			shape.size = Vector3(3.6, 2.6, 2.1)
			collision.shape = shape
			collision.position = Vector3(x, y + 1.25, z)
			barrier_body.add_child(collision)

func _build_forest() -> void:
	var tree_spots := _make_scatter_transforms(380, 7.0, 0.82, 1.9, true)
	var tree_index := 0
	for source_data in TREE_SOURCES:
		var count: int = int(source_data["count"])
		var placements: Array[Transform3D] = []
		for i in count:
			if tree_index < tree_spots.size():
				var placement := tree_spots[tree_index]
				if source_data.has("instance_scale"):
					placement.basis = placement.basis.scaled(Vector3.ONE * float(source_data["instance_scale"]))
				placements.append(placement)
				tree_index += 1
		if placements.is_empty():
			continue
		var source_path: String = source_data["path"]
		var packed := load(source_path) as PackedScene
		if packed == null:
			push_warning("Chapter 1 tree asset did not load: " + source_path)
			continue
		var probe := packed.instantiate() as Node3D
		if probe == null:
			continue
		if probe is SingleTreeAsset:
			probe.tree_node_name = str(source_data["node"])
			probe.model_scale = float(source_data["scale"])
		generated.add_child(probe)
		await get_tree().process_frame
		var mesh_nodes: Array[MeshInstance3D] = []
		_collect_meshes(probe, mesh_nodes)
		var source_inverse := probe.global_transform.affine_inverse()
		var local_bounds := _meshes_bounds(mesh_nodes, source_inverse)
		var normalization := 1.0
		if source_data.has("height") and local_bounds.size.y > 0.001:
			normalization = float(source_data["height"]) / local_bounds.size.y
		var normalizing_offset := Vector3(-local_bounds.get_center().x, -local_bounds.position.y, -local_bounds.get_center().z) * normalization
		var normalize_transform := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * normalization), normalizing_offset)
		for mesh_node in mesh_nodes:
			if mesh_node.mesh == null:
				continue
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = _mesh_with_active_materials(mesh_node, true)
			multimesh.instance_count = placements.size()
			var relative_mesh := normalize_transform * source_inverse * mesh_node.global_transform
			for instance_id in placements.size():
				multimesh.set_instance_transform(instance_id, placements[instance_id] * relative_mesh)
			var batch := MultiMeshInstance3D.new()
			batch.name = "%s_%s" % [source_path.get_file().get_basename(), mesh_node.name]
			batch.multimesh = multimesh
			batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -12, -WORLD_HALF), Vector3(WORLD_HALF * 2, 45, WORLD_HALF * 2))
			batch.visibility_range_end = 205.0
			batch.visibility_range_end_margin = 14.0
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			generated.add_child(batch)
		probe.queue_free()
		await get_tree().process_frame
		_add_tree_collisions(placements, 10)
	var bushes := _make_scatter_transforms(155, 5.4, 0.72, 1.3, false)
	await _add_multimesh_scene(BUSH_SCENE, bushes, "ForestBushes")
	var grass_patches := _make_scatter_transforms(210, 3.2, 0.58, 1.12, false)
	await _add_multimesh_scene(GRASS_SCENE, grass_patches, "ForestGrassPatches")
	var grass_clumps := _make_scatter_transforms(320, 3.0, 0.6, 1.25, false)
	await _add_multimesh_scene(GRASS_CLUMP_SCENE, grass_clumps, "ForestGrassClumps")
	await _add_fallen_branches()

func _add_fallen_branches() -> void:
	var branch_spots := _make_scatter_transforms(24, 7.0, 0.62, 1.05, false)
	for placement_index in branch_spots.size():
		var branch_transform := branch_spots[placement_index]
		var yaw := _rng.randf_range(-PI, PI)
		var branch_scale := branch_transform.basis.get_scale()
		branch_transform.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5).scaled(branch_scale)
		branch_transform.origin.y += 0.24
		branch_spots[placement_index] = branch_transform
	var probe := TREE_WRAPPER.instantiate() as SingleTreeAsset
	probe.tree_node_name = "tree7"
	probe.model_scale = 0.0015
	generated.add_child(probe)
	await get_tree().process_frame
	var branch_meshes: Array[MeshInstance3D] = []
	_collect_meshes(probe, branch_meshes)
	var source_inverse := probe.global_transform.affine_inverse()
	for mesh_node in branch_meshes:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _mesh_with_active_materials(mesh_node, true)
		multimesh.instance_count = branch_spots.size()
		var relative_mesh := source_inverse * mesh_node.global_transform
		for instance_id in branch_spots.size():
			multimesh.set_instance_transform(instance_id, branch_spots[instance_id] * relative_mesh)
		var batch := MultiMeshInstance3D.new()
		batch.name = "FallenBranches_%s" % mesh_node.name
		batch.multimesh = multimesh
		batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -4, -WORLD_HALF), Vector3(WORLD_HALF * 2, 12, WORLD_HALF * 2))
		batch.visibility_range_end = 100.0
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(batch)
	probe.queue_free()

func _add_multimesh_scene(packed: PackedScene, placements: Array[Transform3D], label: String) -> void:
	var source := packed.instantiate() as Node3D
	if source == null:
		return
	generated.add_child(source)
	await get_tree().process_frame
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(source, meshes)
	var source_inverse := source.global_transform.affine_inverse()
	for mesh_node in meshes:
		if mesh_node.mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh_with_active_materials(mesh_node, false)
		mm.instance_count = placements.size()
		var relative := source_inverse * mesh_node.global_transform
		for i in placements.size():
			mm.set_instance_transform(i, placements[i] * relative)
		var batch := MultiMeshInstance3D.new()
		batch.name = "%s_%s" % [label, mesh_node.name]
		batch.multimesh = mm
		batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -5, -WORLD_HALF), Vector3(WORLD_HALF * 2, 20, WORLD_HALF * 2))
		batch.visibility_range_end = 130.0
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(batch)
	source.queue_free()

func _make_scatter_transforms(count: int, path_margin: float, min_scale: float, max_scale: float, forest_only: bool) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var attempts := 0
	while result.size() < count and attempts < count * 45:
		attempts += 1
		var x := _rng.randf_range(-WORLD_HALF + 8.0, WORLD_HALF - 8.0)
		var z := _rng.randf_range(-WORLD_HALF + 8.0, WORLD_HALF - 8.0)
		if absf(x - _road_center_x(z)) < path_margin:
			continue
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 11.0:
			continue
		if Vector2(x - _key_position.x, z - _key_position.z).length() < 3.8:
			continue
		if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 16.0:
			continue
		if forest_only and absf(x - _road_center_x(z)) < 10.0:
			continue
		var rotation := _rng.randf_range(-PI, PI)
		var scale := _rng.randf_range(min_scale, max_scale)
		if forest_only and _rng.randf() < 0.13:
			scale *= 1.28
		var transform := Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z), z))
		result.append(transform)
	return result

func _add_tree_collisions(placements: Array[Transform3D], max_count: int) -> void:
	for i in mini(placements.size(), max_count):
		var body := StaticBody3D.new()
		body.name = "TreeTrunkCollision_%03d" % i
		var collision := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.24 * placements[i].basis.get_scale().x
		cylinder.height = 4.8 * placements[i].basis.get_scale().y
		collision.shape = cylinder
		collision.position.y = cylinder.height * 0.5
		body.position = placements[i].origin
		body.add_child(collision)
		generated.add_child(body)

func _scatter_rocks() -> void:
	for i in 58:
		var z := _rng.randf_range(-108.0, 103.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * _rng.randf_range(5.5, 13.0)
		if absf(x) > WORLD_HALF - 5.0:
			continue
		if Vector2(x - _gate_position.x, z - _gate_position.z).length() < 13.0:
			continue
		var rock_index := _rng.randi_range(1, 70)
		var rock_path := "res://scenes/environment/rocks/rock_%02d.tscn" % rock_index
		var packed := load(rock_path) as PackedScene
		if packed == null:
			continue
		var rock := packed.instantiate()
		rock.name = "MossyRoadsideRock_%02d" % i
		rock.position = Vector3(x, _terrain_height(x, z), z)
		rock.rotation.y = _rng.randf_range(-PI, PI)
		var size := _rng.randf_range(0.5, 1.12)
		rock.scale = Vector3.ONE * size
		generated.add_child(rock)

func _add_mud_patches() -> void:
	var mud_material := MUD_MATERIAL.duplicate() as StandardMaterial3D
	mud_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mud_material.roughness = 0.96
	for i in 34:
		var z := _rng.randf_range(-105.0, 102.0)
		var center_x := _road_center_x(z) + _rng.randf_range(-4.1, 4.1)
		var center := Vector3(center_x, _terrain_height(center_x, z) + 0.04, z)
		var patch := MeshInstance3D.new()
		patch.name = "WetMudPatch_%02d" % i
		var mesh_builder := SurfaceTool.new()
		mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var radius_x := _rng.randf_range(0.55, 1.4)
		var radius_z := _rng.randf_range(0.9, 2.1)
		var rotation := _rng.randf_range(-PI, PI)
		var sides := 10
		for side_index in sides:
			var angle_a := TAU * float(side_index) / sides + rotation
			var angle_b := TAU * float(side_index + 1) / sides + rotation
			var point_a := Vector3(center_x + cos(angle_a) * radius_x, _terrain_height(center_x + cos(angle_a) * radius_x, z + sin(angle_a) * radius_z) + 0.045, z + sin(angle_a) * radius_z)
			var point_b := Vector3(center_x + cos(angle_b) * radius_x, _terrain_height(center_x + cos(angle_b) * radius_x, z + sin(angle_b) * radius_z) + 0.045, z + sin(angle_b) * radius_z)
			_add_vertex(mesh_builder, center, Vector2(0.5, 0.5))
			_add_vertex(mesh_builder, point_b, Vector2(0.5 + cos(angle_b) * 0.5, 0.5 + sin(angle_b) * 0.5))
			_add_vertex(mesh_builder, point_a, Vector2(0.5 + cos(angle_a) * 0.5, 0.5 + sin(angle_a) * 0.5))
		mesh_builder.generate_normals()
		patch.mesh = mesh_builder.commit()
		patch.material_override = mud_material
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(patch)

func _setup_ambience() -> void:
	_ambient_event_timer = Timer.new()
	_ambient_event_timer.name = "DistantForestEvents"
	_ambient_event_timer.one_shot = true
	_ambient_event_timer.timeout.connect(_play_ambient_event)
	add_child(_ambient_event_timer)
	_schedule_ambient_event()

func _schedule_ambient_event() -> void:
	if is_instance_valid(_ambient_event_timer):
		_ambient_event_timer.start(_rng.randf_range(27.0, 54.0))

func _play_ambient_event() -> void:
	var keys := ["owl", "wolf_howl", "leaves", "monster_growl", "thunderstorm"]
	var key: String = keys[_rng.randi_range(0, keys.size() - 1)]
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var distance := _rng.randf_range(14.0, 34.0)
	var direction := player.global_transform.basis * Vector3(side * distance, 0.0, -_rng.randf_range(8.0, distance))
	var position := player.global_position + direction
	position.y = _terrain_height(position.x, position.z) + 1.0
	AudioManager.play_positional_sfx(key, position, 44.0)
	_schedule_ambient_event()

func _set_objective(text: String) -> void:
	if _current_objective == text:
		return
	_current_objective = text
	if player.has_method("set_objective"):
		player.set_objective(text)

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func _mesh_with_active_materials(mesh_node: MeshInstance3D, repair_tree: bool) -> Mesh:
	var copied := mesh_node.mesh.duplicate() as ArrayMesh
	if copied == null:
		return mesh_node.mesh
	for surface_index in copied.get_surface_count():
		var material: Material = mesh_node.get_active_material(surface_index)
		if material == null:
			continue
		if repair_tree and material is StandardMaterial3D:
			var repaired := material.duplicate() as StandardMaterial3D
			repaired.roughness = 0.94
			repaired.metallic = 0.0
			copied.surface_set_material(surface_index, repaired)
		else:
			copied.surface_set_material(surface_index, material)
	return copied

func _meshes_bounds(meshes: Array[MeshInstance3D], source_inverse: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh_node in meshes:
		var relative := source_inverse * mesh_node.global_transform
		var source_bounds := mesh_node.mesh.get_aabb()
		for x in [source_bounds.position.x, source_bounds.end.x]:
			for y in [source_bounds.position.y, source_bounds.end.y]:
				for z in [source_bounds.position.z, source_bounds.end.z]:
					var point := relative * Vector3(x, y, z)
					result = AABB(point, Vector3.ZERO) if first else result.expand(point)
					first = false
	return result
