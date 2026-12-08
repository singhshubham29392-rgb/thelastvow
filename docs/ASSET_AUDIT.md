# Asset audit

Audit scope: existing `assets/` and `audio/` trees in this project. The source model assets were not moved, edited, or deleted. Updated inventory count: 5,059 files under `assets/` and 13 MP3 files under `audio/` (plus their import sidecars).

## Classification

| Class | Findings | Handling |
|---|---|---|
| Ready to use | Godot-importable GLB/glTF and supported audio/images, subject to import completion | Load by original `res://assets/...` and `res://audio/...` paths. GLB samples selected for the foundation scene: `assets/trees.glb`, `assets/70_stylized_rocks.glb`. |
| Requires material repair | Imported models/textures with external maps, DirectX normals, HDRP/Unity mask maps, alpha foliage, or unsupported material features | Inspect imported materials in Godot; build Godot `StandardMaterial3D` equivalents and convert normal-map conventions as needed. `Textures/`, `DVK_Textures/`, `TEXTURES_UnityHDRP/` are texture sources, not complete materials. |
| Requires conversion | FBX/OBJ/Blend and engine-specific project assets | Prefer GLB/glTF export from Blender/Unity/Unreal; OBJ/FBX may import with limitations and must be checked in-editor. `.blend` import requires Blender configured. |
| Unsupported directly | Unreal `.uasset`/`.umap` packages (44 `.uasset` files found) and Unity scenes, prefabs, shaders, animator controllers, serialized assets | Not Godot resources. Recreate behavior, shaders, and scenes in Godot or export source meshes/textures to interoperable formats. |
| Duplicate or unnecessary metadata | Godot `.import` sidecars are import settings, not duplicate content. `Necromanser+unity/Necromanser/Library/` contains generated Unity cache (including `ShaderCache`) and should be excluded from exports. | Retain source and import metadata. Do not include Unity `Library/` in game exports; no deletion performed. |
| Missing dependencies | Possible source model texture references, Blender/FBX import tooling, proprietary engine references | Verify per-model after import; see `MISSING_ASSETS.md`. No source files were removed. |

## Requested asset presence

All names below were found in the asset tree by filename or containing folder. The `bab.fbx` house gate, extracted Driveway Gate Old castle entrance, and Phase 01.1 reusable wrappers were loaded and tested.

`70_stylized_rocks.glb`, `barren_soil.glb`, `mud_material.glb`, `gravel_road.glb`, `grass.glb`, `grass_patches.glb`, `trees.glb`, `low_poly_tree_scene_free.glb`, `tree_with_ferns_and_moss.glb`, `big-banyan-tree-3d-model-free/`, `real_bush/`, `Car_Free_01/`, `Hohenzollern_Castle_(blend)/`, `Horror+corridor/`, `Horror.obj`, `monster+insects.fbx`, `FleshMutantMonster/`, `Necromanser+unity/`, `Post_apocalypse_kitbash_free/`, `Round_table_and_chair/`, `bed.blend`, `MonkeyTeeth.blend`, `DVK_Textures/`, `Textures/`, `TEXTURES_UnityHDRP/`.

## Gate role clarification and Blackwood entrance source

- `res://assets/bab.fbx` (1,227,408 bytes) is the HOUSE gate, with key prop `res://assets/Key.fbx` (242,496 bytes). Both import as `PackedScene`; originals are unchanged. `HouseGate.tscn` retains the 15-mesh FBX assembly, scene-local material overrides, fitted frame/leaf collisions, and two pivot-driven leaves. Locking and required-key behavior remain configurable. The house gate has no Chapter 2 exit trigger and does not use the castle opening sound.
- The old `CastleGate.tscn` path is retained as a deprecated compatibility alias to `HouseGate.tscn`; PlayerTest does not use it as the castle entrance.
- The extracted Blackwood gate model is `res://assets/gate_fbx/gate_fbx.fbx`; eight extracted diffuse/normal maps are under `res://assets/gate_textures/textures/`. The source files are not modified. `CastleEntranceGate.tscn` imports and uses this FBX.
- `Gate Details.txt` allows commercial use with credits, but the creator name, source page, and exact credit text are absent. Record attribution before release.

## Import status limits

Godot 4.7.2 was identified from the project's saved editor path. F5 launches Chapter 1; `PlayerTest.tscn` remains available. Focused validation loads all 8 Phase 01.1 wrappers and all 70 rock variants. A graphical capture of the Mobile renderer showed the playable level, repaired car, and castle approach. Headless dummy-renderer foliage material warnings are separate from missing resources. Renderer remains Mobile and Jolt physics is preserved.

All 13 MP3 files have matching `.mp3.import` sidecars and are registered in `scripts/autoload/audio_manager.gd`: night ambience, wind, leaf rustle, cricket ambience, thunderstorm, owl, forest footsteps, wolf howl, monster growl, heavy rain, heartbeat, suspense tension, and `castle_gate_open`. Castle SFX routing and one-shot playback are covered by the gate test. Headless checks validate stream/import state, not acoustic quality.

## Phase 01.1 visual repair audit

The existing source files remain intact. Reusable Godot scenes and per-instance material overrides are used for repairs.

| Source | Inspection result | Godot-side repair / limitation |
|---|---|---|
| `res://assets/Car_Free_01/Car_Free_01/Car_Free_01.fbx` | Imports as two adjacent car mesh nodes; each has UVs. Original `Car_Free_01_Texture.png` is present but no material is assigned to the mesh surfaces. | `scenes/environment/vehicles/Car_Free_01.tscn` extracts only `Car_free_01_1`, applies `materials/car_paint.tres` using the actual texture, scales to 0.5 (about 1.97 × 1.28 × 4.84 m) and adds a simplified box collider. The FBX is unchanged. |
| `res://assets/trees.glb` | Seven tree groups and 14 meshes; aggregate bounds are about 4,424 × 3,021 × 4,324 source units, indicating millimeter-scale import data. `tree1` is the current sample. | `scenes/environment/trees/StylizedTree.tscn` extracts one group at 0.0015 scale (approximately 2.7 m high), centers it at the ground origin, repairs copied material roughness/metal values, and adds a trunk cylinder collider. |
| `res://assets/70_stylized_rocks.glb` | One collection scene contains 70 individual meshes, not a single rock. The source provides rock color textures/materials. | 70 independent `rock_01.tscn`…`rock_70.tscn` scenes were generated, each with one imported mesh and convex collision. Original collection is untouched. |
| `res://assets/barren_soil.glb` | Imported terrain is about 24 × 25 m with albedo, packed roughness/AO, and normal maps. | `materials/terrain_barren_soil.tres` assigns maps to the correct channels with roughness 1 and normal strength 0.85; `BarrenSoil.tscn` adds a floor collider. This material textures the showcase ground. |
| `res://assets/mud_material.glb` | Imported plane is about 602 × 602 source units, with albedo, roughness and normal maps. | `materials/terrain_mud.tres` and `MudTerrain.tscn` normalize with a 0.01 wrapper scale, tile PBR maps, and add floor collision. |
| `res://assets/gravel_road.glb` | Eight meshes, approximately 1.81 × 0.19 × 4.03 m, with its texture assigned. | `GravelRoad.tscn` retains imported material. It is a thin visual road strip and relies on terrain collision underneath so it cannot form a raised obstacle. |
| `res://assets/grass.glb` | Two meshes, roughly 12.7 × 2.16 × 13 source units; alpha cutout and normal maps are present. | `GrassClump.tscn` applies 0.1 scale and per-instance cutout material repair. |
| `res://assets/grass_patches.glb` | Three meshes, approximately 506 × 129 × 524 source units; source material was metallic despite being foliage. | `GrassPatches.tscn` applies 0.01 scale and duplicate material overrides (metallic 0, roughness 0.9, alpha scissor, double-sided foliage). |
| `res://assets/real_bush/scene.gltf` | Nine meshes, approximately 239 × 145 × 267 source units; base color, normal, and metallic-roughness maps are present; imported metal value is inappropriate for leaves. | `RealBush.tscn` scales by 0.01 and repairs duplicate materials to nonmetallic, rough, double-sided alpha cutouts. |

`low_poly_tree_scene_free.glb` is a very dense 2,712-mesh scene with mixed materials and remains unused. `tree_with_ferns_and_moss.glb` is used as one forest variant in Chapter 1. The banyan folder remains unused pending scale and material review.

`scenes/environment/AssetShowcase.tscn` remains available through `scenes/foundation_test.tscn`. F5 launches `scenes/chapters/chapter_01/chapter_01.tscn`; the existing showcase and `PlayerTest.tscn` remain available for inspection and technical tests.

### Casing and remaining import limitation

Texture import sidecars under `assets/Textures/` that referenced `assets/textures/` were checked and corrected to the actual `Textures` spelling where the sidecar is authoritative. One warning remains in generated `MonkeyTeeth.blend` import data: its embedded glTF URI points to `../../assets/textures/texture_diffuse.png`, while the preserved source is `assets/Textures/texture_diffuse.png`. This asset is not required for Chapter 1 and is not referenced by PlayerTest, so the warning is known and non-blocking for the current milestone. The Blender source was not modified. Godot also prints host certificate-store and restricted `user://` write errors unrelated to game resources.
