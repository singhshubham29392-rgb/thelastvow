"""Build a mobile-ready LOD from the original Hohenzollern Castle Blender asset.

The source blend and source texture are never modified. Run with Blender 4+:
  blender --background assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend --python tools/build_mobile_castle_lod.py
"""

import bpy
import os

OUTPUT = os.path.abspath("assets/mobile/Hohenzollern_Castle_mobile_lod.glb")
TRIANGLE_RATIO = 0.12
MOBILE_TEXTURE = os.path.abspath("assets/mobile/HZ3_u1_v1_mobile_2k.jpg")

mesh_objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
if not mesh_objects:
    raise RuntimeError("No castle mesh found in source scene")

for obj in mesh_objects:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    modifier = obj.modifiers.new("Mobile Castle LOD", "DECIMATE")
    modifier.decimate_type = "COLLAPSE"
    modifier.ratio = TRIANGLE_RATIO
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.select_set(False)

mobile_image = bpy.data.images.load(MOBILE_TEXTURE, check_existing=False)
for material in bpy.data.materials:
    if not material.use_nodes or material.node_tree is None:
        continue
    for node in material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image is not None:
            node.image = mobile_image

os.makedirs(os.path.dirname(OUTPUT), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for obj in mesh_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = mesh_objects[0]
bpy.ops.export_scene.gltf(
    filepath=OUTPUT,
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_image_format="JPEG",
)
print("MOBILE_CASTLE_LOD_EXPORTED", OUTPUT)
print("MOBILE_CASTLE_LOD_TRIANGLES", sum(len(obj.data.polygons) for obj in mesh_objects))
