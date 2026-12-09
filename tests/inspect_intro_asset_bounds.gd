extends SceneTree

const ASSETS := [
	"res://assets/WhiteWeddingDressGirl.fbx",
	"res://assets/Round_table_and_chair/Round_table_and chairs.fbx",
	"res://assets/Key.fbx",
	"res://scenes/environment/vehicles/Car_Free_01.tscn",
]

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	for path in ASSETS:
		var packed := load(path) as PackedScene
		if packed == null:
			print("ASSET_FAIL " + path)
			continue
		var root := packed.instantiate()
		var bounds := AABB()
		var first := true
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			if node is MeshInstance3D and node.mesh:
				var mesh_bounds: AABB = (node as MeshInstance3D).transform * (node as MeshInstance3D).mesh.get_aabb()
				bounds = mesh_bounds if first else bounds.merge(mesh_bounds)
				first = false
			for child in node.get_children(): stack.append(child)
		print("ASSET_BOUNDS path=%s children=%d bounds=%s" % [path, root.get_child_count(), str(bounds)])
		root.free()
	quit()
