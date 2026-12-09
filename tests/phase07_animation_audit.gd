extends Node

const FILES := [
	"Left Turn.fbx", "Right Turn.fbx", "Zombie Attack (1).fbx", "Zombie Attack.fbx",
	"Zombie Crawl.fbx", "Zombie Death.fbx", "Zombie Idle.fbx", "Zombie Reaction Hit.fbx",
	"Zombie Run.fbx", "Zombie Walk.fbx",
]

func _ready() -> void:
	call_deferred("_audit")

func _audit() -> void:
	for file_name in FILES:
		var path: String = "res://assets/animations/" + file_name
		var packed := load(path) as PackedScene
		if packed == null:
			print("PHASE07_AUDIT missing_scene=%s" % path)
			continue
		var instance := packed.instantiate()
		add_child(instance)
		await get_tree().process_frame
		var report := {"file": file_name, "meshes": 0, "triangles": 0, "skeleton_count": 0, "bone_count": 0, "animations": [], "materials": 0, "textures": 0}
		_collect(instance, report)
		print("PHASE07_AUDIT:%s" % JSON.stringify(report))
		instance.free()
	await get_tree().process_frame
	get_tree().quit()

func _collect(node: Node, report: Dictionary) -> void:
	if node is Skeleton3D:
		var skeleton := node as Skeleton3D
		report.skeleton_count = int(report.skeleton_count) + 1
		report.bone_count = maxi(int(report.bone_count), skeleton.get_bone_count())
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		report.meshes = int(report.meshes) + 1
		var mesh := (node as MeshInstance3D).mesh
		for surface_index in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface_index)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			report.triangles = int(report.triangles) + (indices.size() if not indices.is_empty() else vertices.size()) / 3
			var material := (node as MeshInstance3D).get_active_material(surface_index)
			if material != null:
				report.materials = int(report.materials) + 1
				if material is BaseMaterial3D and (material as BaseMaterial3D).albedo_texture != null:
					report.textures = int(report.textures) + 1
	if node is AnimationPlayer:
		var player := node as AnimationPlayer
		for animation_name in player.get_animation_list():
			var animation := player.get_animation(animation_name)
			var roots: Array[String] = []
			var track_count := animation.get_track_count()
			for track_index in track_count:
				var track_path := str(animation.track_get_path(track_index))
				var property := track_path.to_lower()
				if property.contains("root") and (property.contains("position") or property.contains("rotation")):
					roots.append(track_path)
			(report.animations as Array).append({"name": str(animation_name), "duration": animation.length, "loop_mode": animation.loop_mode, "tracks": track_count, "root_tracks": roots})
	for child in node.get_children():
		_collect(child, report)
