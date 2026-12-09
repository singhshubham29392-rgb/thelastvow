# Asset usage map

Original source paths remain under `res://assets/`; no asset was copied or renamed.

## Phase 07.4 expansion assets

Extension chunks reuse tree meshes derived from `res://assets/low_poly_tree_scene_free.glb` through the existing tree wrapper and the selected textured grass mesh from `res://scenes/environment/foliage/GrassPatches.tscn` (`grasspatch2_grass1_0`) in spatially grouped MultiMeshes. Rocks reuse `res://scenes/environment/rocks/rock_11.tscn`; cabin/checkpoint/sign materials reuse `res://materials/blackwood_gate_stone.tres`; dirt paths reuse `res://materials/road_jungle_mud.tres`. No new source asset was copied or changed for this expansion.

| Use | Resource paths | Notes |
|---|---|---|
| Visual showcase | `res://scenes/environment/AssetShowcase.tscn`; main test entry `res://scenes/foundation_test.tscn` | `scripts/foundation_test.gd` creates a textured ground, neutral lighting, 1.8 m scale reference, and organized sample layout. |
| Chapter 1 â€” The Forgotten Road | `res://scenes/chapters/chapter_01/chapter_01.tscn`; `res://scripts/chapters/chapter_01/chapter_01_level.gd` | F5 launch scene with generated terrain, continuous road, instanced forest, repaired crash car, ordered pickups, castle entrance, and collision barricades. `PlayerTest.tscn` remains available. |
| Vehicle | `res://assets/Car_Free_01/Car_Free_01/Car_Free_01.fbx`; `res://materials/car_paint.tres`; `res://scenes/environment/vehicles/Car_Free_01.tscn` | Wrapper extracts the first car mesh only from a two-car FBX, assigns its actual texture, normalizes it to about 4.8 m long, and adds a simple box collider. |
| Individual rocks | `res://assets/70_stylized_rocks.glb`; `res://scenes/environment/rocks/rock_01.tscn`Ã¢â‚¬Â¦`rock_70.tscn` | One-time extractor created 70 single-mesh scenes with convex collision. Original GLB remains unchanged; do not instance its collection root for a single rock. |
| Normalized tree | `res://assets/trees.glb`; `res://scenes/environment/trees/StylizedTree.tscn` | Wrapper selects `tree1`, normalizes millimeter-scale import to ~2.7 m, preserves copied materials and adds trunk collision. |
| Ground and terrain | `res://assets/barren_soil.glb`; `res://materials/terrain_barren_soil.tres`; `res://assets/mud_material.glb`; `res://materials/terrain_mud.tres`; `res://assets/gravel_road.glb`; `res://scenes/environment/terrain/` | BarrenSoilTile and MudTerrainTile have simple floor colliders and PBR maps. GravelRoadSegment is a thin visual strip and relies on terrain collision underneath. |
| Foliage | `res://assets/grass.glb`; `res://assets/grass_patches.glb`; `res://assets/real_bush/scene.gltf`; `res://scenes/environment/foliage/` | Wrapper scenes normalize model scale and duplicate/repair materials for cutout transparency, roughness and nonmetallic vegetation. |
| Chapter 1 grass | `res://assets/grass_patches.glb` â†’ `grasspatch2_grass1_0` from `res://scenes/environment/foliage/GrassPatches.tscn` | The playable forest uses this single textured broad-leaf grass clump (89,666 instances) in 24 m MultiMesh cells across the whole map and over most of the road; a narrow central muddy/gravel guide remains visible. `grass_patches_0.png` is the albedo, `_1` specular/gloss, and `_2` normal map; all are 1024Ãƒâ€”1024, not 4K. Grass uses no collision. Reed and low-poly grass variants are not instanced in Chapter 1. |
| Leafy forest trees | `res://assets/low_poly_tree_scene_free.glb`; selected groups `Bark_001_2669` and `Bark_2671` | Chapter 1 extracts only the two textured Bark/Leaves groups (no demo ground or placeholder surfaces), normalizes each to 13 m, and batches trunks/leaves with MultiMesh across the playable map. Each variant generates 210 placements with simple terrain-grounded trunk collision. |
| Recently added mud/grass sample | `res://assets/Grass,+Mud,+and+Puddles.gltf` | `Group2` mud/puddle geometry is extracted as a road-only overlay. Its eight referenced images are absent under `res://assets/textures/`, so the copied mesh uses `res://materials/road_jungle_mud.tres` made from the existing mud PBR textures. The sample's hundreds of grass nodes are not instanced separately. |
| Other tree candidates | `res://assets/tree_with_ferns_and_moss.glb`; `res://assets/big-banyan-tree-3d-model-free/source/azx2.glb` | Audited but not mass-instanced: scanned fern tree is a large combined mesh and banyan has thousands of leaf nodes, making both expensive for mobile. |
| House gate | `res://assets/bab.fbx`; scene `res://scenes/interactables/HouseGate.tscn` | This is the house entrance gate only. It retains the 15-mesh model, scene-local materials, fitted frame/leaf collision and two pivot-driven leaves. Lock/key behavior is configurable; it has no chapter exit trigger or castle SFX. |
| Legacy gate path | `res://scenes/interactables/CastleGate.tscn` | Deprecated compatibility alias that loads `HouseGate.tscn`; never use it at Blackwood Castle. |
| Blackwood castle entrance | `res://assets/gate_fbx/gate_fbx.fbx`; scene `res://scenes/interactables/CastleEntranceGate.tscn` | Uses the extracted Driveway Gate Old FBX and eight maps under `res://assets/gate_textures/textures/`; house `bab.fbx` is not substituted. Gate integration test passes. Creator/source attribution is still missing. |
| Castle key prop | `res://assets/Key.fbx`; `res://scenes/interactables/CastleKeyPickup.tscn` | Reused FBX visual in the PlayerTest pickup. Interaction adds `castle_key` to GameManager inventory. |
| Flashlight pickup | `res://scenes/interactables/FlashlightPickup.tscn`; player light in `res://scenes/player/Player.tscn` | Collectible is placed on the crash car roof, grants the inventory item, and enables the camera-mounted spotlight; F toggles it. There is no separate flashlight prop model. |
| Medical kit pickup | `res://scenes/interactables/MedicalKitPickup.tscn` | Godot-native compact pickup visual because no medical kit source model was found; collected through the shared ray interaction. |
| Interior/architecture | `res://assets/Horror+corridor/Horror corridor/Model.fbx`; `res://assets/Horror.obj`; `res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend`; `res://assets/bed.blend`; `res://assets/MonkeyTeeth.blend`; `res://assets/Round_table_and_chair/` | Convert/import and inspect material dependencies before production use. |
| Characters and creatures | `res://assets/monster+insects.fbx`; `res://assets/FleshMutantMonster/`; `res://assets/Necromanser+unity/` | FBX may import; Unreal packages are incompatible as-is; Unity project must be recreated/exported. |
| Texture sources | `res://assets/DVK_Textures/`; `res://assets/Textures/`; `res://assets/TEXTURES_UnityHDRP/` | Source maps only; construct Godot materials. |
| Audio keys | `AudioManager.AUDIO_REGISTRY` in `res://scripts/autoload/audio_manager.gd` | All 13 MP3 paths are registered by stable key; `castle_gate_open` points to `res://audio/soundreality-large-metal-gate-door-knocking-544742.mp3` and plays from the castle entrance on SFX. |

Unity `Library/` cache contents are excluded from export using project export filter `*Library/*`; original files remain untouched.

## Chapter 1 horror additions (2026-12-09)

- `res://assets/monster+insects.fbx`: imported for brief unidentified, near-black forest silhouettes only. Runtime inspection found 55 mesh nodes, one skeleton, 120,666 triangles and no animation clips. The source remains untouched. The director pools one actor, normalizes the silhouette to 2.55 m, disables its shadows, sets a short visibility range, validates camera line-of-sight and spawn clearance, and hides it after the cue. No full enemy AI or Hariom reveal is attached.
- `AudioManager.AUDIO_REGISTRY` keys reused by the horror director: `forest_footsteps`, `leaves`, `owl`, `wolf_howl`, `monster_growl`, `thunderstorm`, `heartbeat`, `wind`, `night_ambience`, and `heavy_rain`. Positional cues use capped `AudioStreamPlayer3D` nodes on SFX. The event code does not add or generate recordings.
- `res://scenes/horror/HorrorZone.tscn` is the reusable sphere-trigger scene. Chapter 1 makes per-anchor instances with independent sphere shapes; these contain no render mesh and do not block the player.
- `res://scripts/horror/` contains the event resource, director, route monitor, fear controller, zone and jumpscare controller.
- Android's curated export list now includes the horror manager/scripts/zone and `res://assets/monster+insects.fbx`, whose imported dependencies are therefore eligible for export.

## Phase 03.1 environment details

- Chapter 1's road and environment are generated by `res://scripts/chapters/chapter_01/chapter_01_level.gd`. The gravel road samples the terrain height across its full width; the adjacent soil shoulder fades outward. Grass, bushes, rocks, and trunks use visibility ranges and MultiMesh batches where appropriate.
- Individual rock scenes `res://scenes/environment/rocks/rock_01.tscn` through `rock_70.tscn` are all load-validated. Chapter scatter uses the single-mesh scenes with per-instance grey, earth, and moss tint copies, varied rotation, terrain sinking, and simple collision for larger rocks. The original collection `res://assets/70_stylized_rocks.glb` remains unchanged.
- Foliage materials are repaired in `res://scripts/environment/normalized_imported_asset.gd`: each scene instance duplicates its mesh, fills empty material and shadow slots with rough nonmetallic vegetation materials, and preserves source asset files.
- Chapter 1 forest validation captures live D3D12 frames in `res://tests/phase03_1_*.png`. Current profile: 837,049 triangles / 158 draws in the road view and 605,892 / 98 at the gate view (1152x648, RTX 3050; angle-dependent sample).
- Flashlight gameplay uses a camera-relative SpotLight3D in `res://scenes/player/Player.tscn`; it does not use a handheld mesh. `res://assets/psx-first-person-arms-free-game-assets/arms_rig.glb` exists, but its PSX style does not match the semi-realistic Chapter 1 environment and it has not been integrated.

## Phase 03.2 selected green tree integration

- `res://scripts/chapters/chapter_01/chapter_01_level.gd` extracts the two green tree groups from `low_poly_tree_scene_free.glb`; the imported demo scene is never instanced wholesale and its blank ground/water materials are excluded.
- The two tree variants are normalized to 13 m with source bark and leaf textures retained, tinted for the night palette, and rendered in four MultiMesh batches total. Each variant generates 210 placements across the map after road/pickup/gate clearance filtering; each placement gets a simple trunk collision.
- D3D12 captures for this pass are in `res://tests/phase03_2_*.png`. The start and flashlight views show the added green canopy; close visual inspection still shows sparse undergrowth in some bare soil zones.

## Startup and intro resource usage

- `res://ui/art/the_last_vow_logo.png`: original splash/menu/intro-title/loading logo; source remains unchanged (including its supplied pink backing).
- `res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend`: menu background castle, scene-local material brighten/roughness repair only. Imported model is one mesh / 461,176 triangles; menu use is desktop-validated but still needs mobile optimization.
- `res://scenes/interactables/CastleEntranceGate.tscn`: actual Blackwood double gate with original lanterns and scripted material/collision. Reused visually in menu at reduced scale; no gate interaction logic is invoked there.
- `res://scenes/environment/trees/StylizedTree.tscn`: 14 lightweight background tree instances in the menu SubViewport.
- `res://materials/terrain_mud.tres`: duplicated into a wetter, tiled scene-local material for the menu ground; source unchanged.
- `res://scenes/environment/vehicles/Car_Free_01.tscn`: intro driving/crash composition.
- `res://assets/Round_table_and_chair/Round_table_and chairs.fbx`: wedding furniture and later room table staging.
- `res://assets/WhiteWeddingDressGirl.fbx` and `.fbm/WhiteWeddingDressGirl.fbm/*`: static Khushi wedding shot. Rig/animation suitability for cinematic posing has not been verified here.
- `res://assets/Key.fbx`: parcel/key close-up and existing Chapter 1 pickup uses `res://scenes/interactables/CastleKeyPickup.tscn`.
- Voice files: `res://audio/voice/intro_1.mp3` through `intro_6.mp3`, loaded in timeline order and routed through the Voice bus without looping. The newly imported `intro_4.mp3` has distinct bytes and is played with the supplied 2005 parcel subtitle.
- Ending music: `res://audio/music/The-Last-Vow.mp3`; registered under AudioManager key `ending_theme` and provided via `AudioManager.play_music(..., loop=false)`. Reserved for a future ending; no opening/menu call plays it.
- Menu ambience uses existing AudioManager wind, heavy-rain and suspense registry entries at low volume; menu exit fades those layers.
- `res://resources/cinematics/intro_timeline.json`: editable six-beat story cue order, provisional subtitles, stage IDs and non-narrated hold duration. The 2005 parcel beat currently has no unique source line.
- `res://scenes/chapters/chapter_01/chapter_01.tscn`: preserved Chapter 1 level/spawn/pickup/gate system; now retains a menu-started or loaded session rather than clearing it and shows the wake fade only after normal intro completion/skip.
# Startup and cinematic assets (2026-12-09)

| Purpose | Existing resource | Use/status |
|---|---|---|
| Original title logo | `res://ui/art/the_last_vow_logo.png` | Splash/menu/title reveal; preserved unchanged. |
| Intro voice | `res://audio/voice/intro_1.mp3` through `intro_6.mp3` | AudioManager voice registry, Voice bus, non-looping cue timeline. The newly imported `intro_4.mp3` is distinct from file 3 and is used for the parcel beat. |
| Wedding stage | `res://assets/traditional_wedding_stage_decoration.glb` and `traditional_wedding_stage_decoration_0.png` through `_24.png` | New imported 15-mesh decorated wedding stage set, normalized and instanced for the intro wedding/blackout/disappearance shots; originals remain untouched. |
| Ending theme | `res://audio/music/The-Last-Vow.mp3` | Registered as `ending_theme` on Music bus; not used during startup/menu/intro/gameplay. Measured duration 359.999 s. |
| Castle | `res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend` | Dark distant main-menu and intro establishing view. 461,176 triangles; mobile optimization is required. |
| Blackwood gate | Existing `CastleEntranceGate.tscn` / Driveway Gate Old FBX | Main-menu background world; gameplay gate logic remains separately integrated. |
| Static bride | `res://assets/WhiteWeddingDressGirl.fbx` | Static Khushi wedding silhouette/visual. No rig/animation is used in the intro. |
| Table and chairs | `res://assets/Round_table_and_chair/Round_table_and chairs.fbx` | Existing furniture in sparse wedding/parcel staging. |
| Castle key | `res://assets/Key.fbx` | Staged on tabletop as parcel-story evidence; same source model as the gameplay key. |
| Car | `res://scenes/environment/vehicles/Car_Free_01.tscn` | Controlled intro drive/crash camera staging; Chapter 1 car scene remains unchanged. |
| Forest | Existing Chapter 1 environment assets | Used by gameplay and menu tree silhouettes; intro drive currently lacks a complete forest-road set. |

The intro uses actual existing assets and does not substitute the monster for Hariom. No parcel, voice recorder, Hariom human model, wedding decoration kit, or dedicated scream/crash recording was found in the audited asset set. Source/license attribution for the downloaded entrance gate remains to be completed.

## Chapter 1 horror (2026-12-09)

## Phase 07 active stalker animation rig (2026-12-09)

- `res://assets/animations/*.fbx` â€” ten user-added Mixamo animation sources, all imported and validated. They share the same 72-bone/53-track skeleton and are compiled into `res://resources/enemies/zombie_animation_library.tres`; aliases are `idle`, `walk`, `run`, `crawl`, `attack_primary`, `attack_secondary`, `hit_reaction`, `death`, `turn_left`, and `turn_right`.
- `res://assets/animations/Zombie Idle.fbx` â€” single rendered character rig (14,934 triangles, one mesh/material/texture) used by `res://scenes/enemies/ForestStalker.tscn`.
- `res://tools/build_zombie_animation_library.gd` â€” rebuilds the compact animation library and rejects incompatible bone or track paths. The runtime does not load nine duplicate character FBX scenes.
- `res://scenes/enemies/ForestStalker.tscn` â€” single Chapter 1 `CharacterBody3D`, `NavigationAgent3D`, and `AnimationTree` stalker. It uses existing HorrorDirector, AudioManager, player health/inventory, and gate transition signals.

| Purpose | Existing resource | Use/status |
|---|---|---|
| Scripted horror figure | `res://assets/monster+insects.fbx` | Godot-imported skeleton/mesh, 120,666 triangles, 55 mesh nodes, no clips. Used as a short-lived, instance-material-only anonymous silhouette. Source file and original imported materials are preserved. Verify the package license before distribution. |
| Directional horror audio | Existing `AudioManager` registry: `forest_footsteps`, `leaves`, `owl`, `wolf_howl`, `monster_growl`, `thunderstorm`, `heartbeat` | Reused through the existing SFX/Ambience buses and positional player pool; no replacement recordings fabricated. |
| Key/gate story events | `CastleKeyOnMossyRock`; `CastleEntranceGate.tscn` | Key pickup and castle gate signals start one-shot saved encounters. The HouseGate has no Chapter 2 or castle horror responsibility. |
| Spatial horror map | `res://scenes/horror/HorrorZone.tscn` and 58 live generated anchors | Lightweight area triggers use the current road curve, terrain sampler and actual gameplay prop positions; no source environment assets are duplicated. Five saved road beats hand off to the single animated stalker. |

### Phase 07 horror audio assets

The 14 newly added MP3s, including radio static and the user-designated emergency voice recording, are represented in the existing `AudioManager` registry. The emergency recording is used for the Chapter 1 crash-radio story event. Its creator and rights remain unknown and must be confirmed before distribution. Exact paths, imported durations, known source listings and listening limitations are listed in `HORROR_AUDIO_MAP.md`. The selected two jumpscare recordings are a no-repeat variant key; sound playback remains on the existing SFX/Ambience buses. Intro narration and the ending theme stay on their original keys and are not used as horror cues.

The curated Android and Windows export lists include `res://audio/emergency_audio.mp3` and `res://audio/freesound_community-fm-radio-static-82334.mp3` for the requested radio event. The radio bus applies non-destructive high-pass and low-pass shaping and routes to SFX. The existing damaged car mesh has no separable headlight lights, so the optional headlight flicker has no target. The developer audition scene is not part of release menus or the Android curated export list.
