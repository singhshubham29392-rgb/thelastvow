extends SceneTree
func _initialize(): call_deferred("inspect")
func inspect():
 var packed=load("res://assets/traditional_wedding_stage_decoration.glb") as PackedScene
 var root=packed.instantiate(); get_root().add_child(root); await process_frame
 var stack=[root]; var bounds=AABB(); var first=true; var meshes=0
 while not stack.is_empty():
  var node=stack.pop_back()
  if node is MeshInstance3D and node.mesh:
   meshes+=1; var b=node.global_transform * node.mesh.get_aabb(); bounds=b if first else bounds.merge(b); first=false
  for child in node.get_children(): stack.append(child)
 print("WEDDING_BOUNDS ",bounds," meshes=",meshes," children=",root.get_child_count())
 root.queue_free(); await process_frame; quit()
