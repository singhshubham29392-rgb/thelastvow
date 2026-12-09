extends SceneTree
## One-time Godot tool: extracts the ten supplied FBX clips into one light resource.
## The game then loads one rig and one AnimationLibrary instead of ten duplicate rigs.

const CLIPS := [
	{"file": "Zombie Idle.fbx", "name": "idle", "loop": true},
	{"file": "Zombie Walk.fbx", "name": "walk", "loop": true},
	{"file": "Zombie Run.fbx", "name": "run", "loop": true},
	{"file": "Zombie Crawl.fbx", "name": "crawl", "loop": true},
	{"file": "Zombie Attack.fbx", "name": "attack_primary", "loop": false},
	{"file": "Zombie Attack (1).fbx", "name": "attack_secondary", "loop": false},
	{"file": "Zombie Reaction Hit.fbx", "name": "hit_reaction", "loop": false},
	{"file": "Zombie Death.fbx", "name": "death", "loop": false},
	{"file": "Left Turn.fbx", "name": "turn_left", "loop": false},
	{"file": "Right Turn.fbx", "name": "turn_right", "loop": false},
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/enemies"))
	var library := AnimationLibrary.new()
	var reference_signature := ""
	var reference_animation_root := NodePath()
	var reference_track_signature := ""
	var report: Array[String] = []
	for entry in CLIPS:
		var path := "res://assets/animations/" + str(entry.file)
		var packed := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if packed == null:
			push_error("Phase 07 animation source did not import: " + path)
			quit(1)
			return
		var root := packed.instantiate()
		var skeleton := _find_skeleton(root)
		var animation_player := _find_animation_player(root)
		if skeleton == null or animation_player == null:
			push_error("Animation FBX is missing a Skeleton3D or AnimationPlayer: " + path)
			root.free()
			quit(1)
			return
		var signature := _skeleton_signature(skeleton)
		if reference_signature.is_empty():
			reference_signature = signature
		elif signature != reference_signature:
			push_error("Animation skeleton mismatch; refusing unsafe retarget: " + path)
			root.free()
			quit(1)
			return
		var tracks := _track_signature(animation_player)
		if reference_animation_root.is_empty():
			reference_animation_root = animation_player.root_node
			reference_track_signature = tracks
		elif animation_player.root_node != reference_animation_root or tracks != reference_track_signature:
			push_error("Animation track paths do not match the shared zombie rig: " + path)
			root.free()
			quit(1)
			return
		var selected := _select_clip(animation_player)
		if selected.is_empty():
			push_error("No animation clip found in: " + path)
			root.free()
			quit(1)
			return
		var animation := animation_player.get_animation(selected).duplicate(true) as Animation
		animation.resource_name = str(entry.name)
		animation.loop_mode = Animation.LOOP_LINEAR if bool(entry.loop) else Animation.LOOP_NONE
		library.add_animation(str(entry.name), animation)
		report.append("%s: %s (%.2fs, %d tracks)" % [entry.name, selected, animation.length, animation.get_track_count()])
		root.free()
		packed = null
	var output := "res://resources/enemies/zombie_animation_library.tres"
	var error := ResourceSaver.save(library, output)
	if error != OK:
		push_error("Failed to save extracted animation library: %s" % error_string(error))
		quit(1)
		return
	print("PHASE07_ANIMATION_LIBRARY: rig=%s bones; %s" % [reference_signature.get_slice("|", 0), "; ".join(report)])
	print("Saved " + output)
	quit()

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _skeleton_signature(skeleton: Skeleton3D) -> String:
	var names: Array[String] = []
	for index in skeleton.get_bone_count():
		names.append(skeleton.get_bone_name(index))
	return "%d|%s" % [skeleton.get_bone_count(), ",".join(names)]

func _track_signature(animation_player: AnimationPlayer) -> String:
	var selected := _select_clip(animation_player)
	var animation := animation_player.get_animation(selected)
	var tracks: Array[String] = []
	for index in animation.get_track_count():
		tracks.append("%s:%s" % [animation.track_get_type(index), str(animation.track_get_path(index))])
	tracks.sort()
	return ";".join(tracks)

func _select_clip(animation_player: AnimationPlayer) -> StringName:
	var choices: Array[StringName] = []
	for name in animation_player.get_animation_list():
		if str(name).to_upper().ends_with("RESET"):
			continue
		choices.append(name)
	choices.sort()
	return choices[0] if not choices.is_empty() else &""
