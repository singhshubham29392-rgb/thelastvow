# Development progress

## Phase 01.1 status: COMPLETE

The existing Godot project was retained. Godot 4.7.2, the Mobile renderer, Jolt physics, the five autoload managers, the original THE LAST VOW logo, and existing UI assets are preserved.

- The visual showcase remains available at `res://scenes/environment/AssetShowcase.tscn` through `res://scenes/foundation_test.tscn`; the showcase was not rebuilt during final validation.
- Reusable repaired scenes cover one textured car, a normalized tree, all 70 individual rock variants, grass, grass patches, real bush, barren soil, mud, and gravel road. Source model files were not deleted or overwritten.
- Final Phase 01.1 validation: `tests/phase_01_1_asset_validation.gd` loaded all 8 environment wrappers and all 70 rock scenes. It reported `PHASE_01_1_ASSET_LOAD_PASS`.
- A graphical D3D12 capture of the visual showcase was rendered and inspected earlier in this phase. Godot's headless dummy renderer reports three `material is null` errors while processing the cutout foliage wrappers, but each wrapper loads and the foliage is visible in the D3D12 capture. No script parse or missing-resource errors remain in the final editor scan.
- The prior `MonkeyTeeth.blend` lowercase texture URI warning remains documented in `ASSET_AUDIT.md`. That asset is not required for Chapter 1, is not referenced by PlayerTest, and does not block Phase 01.1. The Blender source and texture remain untouched.
- The engine also prints host certificate-store and restricted `user://` log/settings-write errors in this environment; these are not project resource failures.

### Gate role correction

- `res://assets/bab.fbx` is the house gate. It is now organized as `res://scenes/interactables/HouseGate.tscn`. It retains its imported model, materials, collision, and smooth two-leaf motion; locking/key settings remain configurable. It has no chapter exit area, chapter transition behavior, or borrowed castle entrance sound.
- The existing `CastleGate.tscn` path and `castle_gate_runtime_test.tscn` test entry are retained as compatibility files. The scene is explicitly a deprecated alias to HouseGate; its test now verifies the house gate never advances chapters. New code must use `HouseGate.tscn` for that model.
- The castle opening MP3 is registered as `castle_gate_open` and reserved for the separate Blackwood Castle entrance. It is imported as `AudioStreamMP3`; its actual spatial playback state and SFX route were validated before this gate-role correction. It is not assigned to HouseGate.

## Phase 02 status: IN PROGRESS

- `res://scenes/player/PlayerTest.tscn` remains a focused technical test scene; F5 now launches the playable Chapter 1 level.
- Added a shared `res://scenes/player/Player.tscn` with first-person mouse look, WASD movement, sprint, crouch, jump, center-ray interaction, flashlight spot light, logo/HUD, and Android touch action buttons plus screen-drag look support.
- Added flashlight and castle-key pickups. PlayerTest starts a clean Chapter 1 session, grants and toggles the flashlight through interaction, updates key/flashlight HUD state, and includes a sparse road/tree/rock test area using the repaired assets.
- Chapter 2 now uses the same player scene and has ground collision. `PlayerTest` loads `CastleEntranceGate.tscn` only when that specific scene exists; it never substitutes the house gate.
- `tests/player_system_runtime_test.tscn` passed PlayerTest loading, center-ray pickup interaction, flashlight pickup/toggle, key inventory, forward movement, and no-house-gate-substitution checks.
- The separate Blackwood gate is imported from `res://assets/gate_fbx/gate_fbx.fbx`; the extracted maps are under `res://assets/gate_textures/textures/`. `CastleEntranceGate.tscn` uses that FBX, with two leaf pivots, leaf and pillar collision, positional SFX, key lock, and an entrance-only Chapter 2 trigger. The gate integration test passes. Source creator/license attribution is still incomplete.
- `tests/house_gate_runtime_test.tscn` passes configurable key lock, two-leaf animation, and no chapter transition. The legacy castle test entry remains a compatibility alias for HouseGate.

## Current validation limits and next step

Android touch controls still need device testing. The full six-chapter build and monster combat system have not started.

### Final handoff validation note (2026-12-08)

Godot 4.7.2 is installed at the path listed in the Phase 03 request. F5 now launches `res://scenes/chapters/chapter_01/chapter_01.tscn`; `PlayerTest.tscn` remains available for technical checks. The extracted entrance FBX is integrated and its headless integration test passes. This environment reports unrelated `user://logs` and root-certificate-store errors. Android hardware testing has not been performed.

## Chapter 1 gameplay stabilization — Phase 1

- Corrected the goal sequence so distance to the gate cannot bypass the flashlight, medical kit, or key objectives.
- Moved the flashlight to the wreck roof and placed the key beside the wreck. No medical kit source model exists in the asset tree, so `MedicalKitPickup.tscn` provides a small Godot-native pickup using the existing generic ray interaction.
- Added two roadside boulder rows with collision to reduce shoulder bypasses. The castle gate's existing key requirement and leaf/pillar collision remain in place.
- Corrected the entrance FBX leaf offsets under the hinge pivots; the gate now visibly closes across the road before it animates open.
- Interaction prompts now show `[E / USE]`, matching desktop input and the Android touch action label. Inventory detail lists all three required items.
- `tests/chapter_01_runtime_validation.tscn` validates F5 scene choice, player grounding, terrain collision, pickups and objective order, the locked gate, side barrier collision, and instanced foliage. It passed with Godot 4.7.2. Castle gate, HouseGate, PlayerTest, and Phase 01.1 smoke tests also passed in the final validation run.
- Visual road/material/HUD polish and rain/fog density remain outside this gameplay-only pass; review them in the next phase after this build is tested.

## Chapter 1 forest completion and visual validation (2026-12-08)

- Added a deterministic start-area ring of 14 trees using all seven stylized variants and 84 additional roadside tree placements. Together with the 750-instance broad scatter, the route now has 848 stylized trees plus six sparse hero trees; the heavy scanned trees were not mass-copied. Trees remain batched with `MultiMeshInstance3D` and extend to a 210 m visibility range.
- Corrected `SingleTreeAsset` cleanup so its temporary source GLB is detached before the level batches the selected tree. This prevents the entire seven-tree source from being accidentally included in every tree variant.
- Grounded roadside rocks, barrier rocks, bushes, grass patches, and grass clumps using transformed mesh bounds, with a small terrain sink. Added distance culling for rocks and a 72% tree / 32% detail-instance low-quality profile.
- Darkened and softened the moonlit scene, kept a warm wreck light for car readability, widened the road shoulder blend using the soil material, and feathered the generated mud patches. Fog, local light rain, wind/rain ambience, and movement-triggered footsteps remain enabled.
- Separated the compact inventory status from the objective row so the labels remain on distinct lines. The existing logo art remains in place.
- Saved and inspected graphical D3D12 screenshots: `tests/chapter_01_car_view.png`, `tests/chapter_01_midroad.png`, and `tests/chapter_01_castle_approach.png`; the capture script also retains the flashlight view at `tests/chapter_01_flashlight_view.png`.
- Runtime validation passed for Chapter 1, the Blackwood entrance gate, HouseGate, the legacy house-gate alias, and the player system. The graphical capture completed. The performance sample reported 595,260 visible triangles / 149 draw calls from the road view and 606,226 / 97 from the gate view at 1152x648 on an NVIDIA RTX 3050 laptop. This is a desktop measurement, not an Android device result.
- Known validation noise remains: the host cannot write Godot `user://logs` or read its certificate store; the renderer logs null-material warnings while loading temporary source assets, although the post-load scene scan found zero missing material surfaces. Headless shutdown also reports existing resource/object cleanup warnings. Android hardware validation remains outstanding.

## Phase 03.1 final forest polish validation (2026-12-08)

- Preserved the existing Chapter 1 generator, Mobile renderer, Jolt physics, player, inventory, medical kit, audio, and gate systems. No original asset files were overwritten or deleted.
- Fixed missing foliage surface assignments in `NormalizedImportedAsset`: repaired copies now receive a rough, nonmetallic vegetation fallback, and duplicated shadow meshes receive fallback surface materials. The 8 reusable environment wrapper scenes and all 70 separate rock scenes pass the asset load smoke test. Chapter generation now builds temporary tree and foliage extraction sources off-tree with root-relative transforms; they are not added as hidden render instances.
- Repaired road generation to sample terrain at both edges, lowered it close to the ground, increased gravel UV tiling, and widened the feathered soil shoulder. The player regression samples five lanes over the route and confirms terrain support with no collision blockers between the crash site and gate. Rock materials use per-instance grey/brown/moss tinting, rocks are terrain-snapped and partially sunk, and varied pitch/roll reduces repeated upright placement. Gate-side barrier rocks receive the same palette treatment.
- Reduced pale scanned-tree material intensity, adjusted cold moon/ambient/fog balance for nighttime readability, kept rain visible through the camera spotlight, and preserved the strong camera-mounted flashlight beam. Quality presets Low/Medium/High control vegetation/detail ranges, rain count, shadow range, fog balance, and render scale.
- `tests/chapter_01_runtime_validation.tscn` passes the start state, pickup/objective order, locked gate behavior, road support/clearance, collision presence for all seven stylized tree variants, and settings presets. `phase_01_1_asset_validation.gd`, Blackwood gate, HouseGate, and legacy HouseGate alias tests also pass. The tests exercise simple trunk collider shapes and per-instance scale. They do not replace hands-on movement testing on a player device.
- Graphical D3D12 capture completed at 1152x648 and was inspected: `tests/phase03_1_accident_start.png`, `phase03_1_flashlight_off_forest.png`, `phase03_1_flashlight_on_forest.png`, `phase03_1_dense_vegetation.png`, `phase03_1_midroad.png`, `phase03_1_rainy_forest.png`, `phase03_1_castle_approach.png`, and `phase03_1_castle_entrance.png`. Screenshots show a clear route, a readable light pool and rain, and the actual entrance model. Some areas still have sparse floor cover, pale scanned stumps, and the mixed stylized/scanned asset look; those need art review rather than an unqualified visual sign-off.
- Current RTX 3050 desktop profile, Forward Mobile, 1152x648: road camera 837,049 triangles / 158 draws / 131 FPS; gate camera 605,892 triangles / 98 draws / 144 FPS (engine cap). High preset reported 13.47 ms process CPU, 0.95 ms physics CPU, 271.9 MB texture memory, and 2,908.9 MB video memory. Quality samples all hit the 144 FPS cap, so they do not establish a GPU performance difference. The previous saved probe was 595,260/149 road and 606,226/97 gate; camera angle/content changed, so the road triangle comparison is not controlled. Engine GPU frame time is unavailable in this probe.
- Project-side foliage null-material warnings no longer appeared in the latest headless Chapter 1 runtime and asset load checks; the copied mesh surface scan reports zero missing surfaces. External warnings remain: root certificate store access and Godot user log/editor settings writes are denied in this host; one earlier graphical run reported a shader-cache write failure (the final capture did not); and the unused `MonkeyTeeth.blend` path has a case mismatch. The castle entrance test passes but leaves its test-triggered MP3 playback stream referenced at process shutdown because it requests a real scene change. No gameplay script errors or regression assertions occurred. Android hardware/touch performance has not been measured, so a 30 FPS Android target is still unverified.
- The first-person light is a camera-mounted SpotLight3D. The existing `arms_rig.glb` is PSX-styled and is not integrated into the current semi-realistic forest; there is no compatible flashlight-in-hand model. No first-person hands/flashlight mesh appears in the gameplay captures.

### Screenshots and next step

Inspect the eight `tests/phase03_1_*.png` captures before further art decisions. Next, select or create semi-realistic first-person hands and a flashlight model, then do an Android device performance/touch-input pass before expanding Chapter 1 story content.

## Phase 03.2 continuation — green tree asset integration (2026-12-08)

- Audited the imported foliage demo geometry and materials. `low_poly_tree_scene_free.glb` contains two usable green Bark/Leaves tree groups (`Bark_001_2669`, `Bark_2671`) with actual leaf textures; the surrounding demo ground/water objects and blank surfaces are not used.
- Chapter 1 now extracts these groups as 13 m trees, preserves their textures with a restrained night tint, and distributes 210 instances of each variant across the full playable forest map after road/pickup/gate clearance filtering. Leaves and trunks are batched (four MultiMesh draws total); simple trunk colliders use the corrected sampled-terrain trunk-base placement.
- Increased clustered bush and grass populations across the full terrain and added small tufts only at road edges. Mud from the new sample asset is extracted as one road patch; long dark tire tracks and wet mud patches now continue on the road, not only on the shoulders. The new GLTF's original eight texture images are missing, so the extracted mesh uses the existing project mud PBR maps as a fallback.
- Visual inspection rejected the PSX arms rig for the player view because its current animation poses rendered as detached floating forearms, as shown in the user's screenshot. That rig has been removed from the active player. The camera-mounted flashlight remains functional, positioned to follow the view direction; a convincing held flashlight and compatible first-person hands/animations remain blocked on a suitable asset.
- `tests/chapter_01_visual_capture.gd` now saves non-destructive Phase 03.2 captures under `tests/phase03_2_*.png`. D3D12 Forward Mobile graphical capture completed at 1152x648 on an RTX 3050. I inspected the accident start, flashlight-on forest, and castle approach: the start and roadside canopy visibly contain more green tall trees, and the road stays open. The undergrowth remains visibly sparse in some brown areas; the gate approach still lacks a readable distant castle silhouette. These are unfinished art items.
- `tests/chapter_01_controller_collision_test.tscn` passed 35/35 real CharacterBody3D movement cases (walk, sprint, crouch, jump, diagonal) against the seven stylized tree variants. Godot printed its existing object/resource cleanup warnings at shutdown. This test does not validate the newly added green trees through the same movement matrix, nor does it cover rocks, car, pillars, or gate movement.
- Headless editor scan completed without project script parse errors. Remaining environment warnings: root certificate-store access and restricted Godot `user://logs` / editor-settings writes; the unused MonkeyTeeth texture path casing warning persists. One graphical capture run also logged a renderer shader-cache write failure while preparing a temporary tree source. Android device rendering/performance remains untested.
- Flashlight ON/OFF images are captured from the same camera transform by the existing capture script. The light works, but there is still no style-matched handheld flashlight or first-person hand model; the existing PSX arms asset does not match this environment. The castle source is too heavy to use as-is for a distant skyline and needs an optimized silhouette representation.

### Phase 03.2 screenshots

- `tests/phase03_2_accident_start.png`
- `tests/phase03_2_flashlight_off_forest.png`
- `tests/phase03_2_flashlight_on_forest.png`
- `tests/phase03_2_dense_vegetation.png`
- `tests/phase03_2_midroad.png`
- `tests/phase03_2_rainy_forest.png`
- `tests/phase03_2_castle_approach.png`
- `tests/phase03_2_castle_entrance.png`
- `tests/phase03_2_wreck_key_car.png`
- `tests/phase03_2_road_mud_closeup.png`

The supplied Phase 03.2 brief was truncated after the word “Dist” in the crash-scene section. Work above follows the complete visible requirements; no missing tail requirements were inferred.

## Chapter 1 startup grass visibility fix (2026-12-08)

- Root cause: one full-map grass MultiMesh was anchored at the world origin with a short visibility range. The grass existed from scene initialization, but Godot culled the entire batch near the crash-site spawn and it became visible only when the player approached the origin.
- Replaced that global grass batch with 27 spatial MultiMesh cells, each anchored to its local 30 m map area. Each cell is distance culled independently, including the crash-site cell, so the first view does not wait for a late map-wide batch to enter range. Instance count: 3,615 using the existing 150-triangle grass mesh; no original asset was changed.
- Reduced the spawn-clearing exclusion from 10 m to 4.5 m so grass can begin around the starting camera; individual clumps still keep the road and a 2 m radius around the wreck clear. The startup screenshot shows roadside grass from the initial scene view.
- `tests/chapter_01_runtime_validation.tscn` now checks for map-wide grass cells and verifies the nearest cell is within 16 m of the player, so it remains fully visible even at the Low preset. The Chapter 1 runtime validation passed.
- Re-ran the D3D12 Forward Mobile graphical capture on the RTX 3050. All 10 captures saved successfully to `tests/phase03_2_*.png`; inspected `phase03_2_accident_start.png` and `phase03_2_midroad.png` to confirm startup visibility and distance-based cell rendering. The mid-road image shows the selected grass asset as chunky clumps under the flashlight; replacing that asset for a more natural small-blade look remains an art task. Android hardware performance was not measured.

## Forest-wide long grass and overgrown road (2026-12-08)

- Chapter 1 now instances only the long grass mesh `Grass_Reeds_LOD0_Grass_Reeds_0` from `res://assets/grass.glb`. The `grass_patches.glb` batch and extracted low-poly demo grass are no longer placed; their reusable source assets remain untouched. The two green leafy tree variants are placed independently and remain enabled.
- Generated 43,916 terrain-grounded grass instances in 121 spatial MultiMesh cells (24 m each), covering the whole 250 m square map. The same long grass runs across the road except for a narrow center guide so the muddy/gravel route remains readable. Grass has no collision. Preset-specific grass visibility reaches 30 m (Low), 42 m (Medium), and 54 m (High), with all cells constructed before the player receives control.
- Restored the two textured green-tree batches as explicit forest setup steps. This avoids coupling green trees to the disabled low-poly grass helper.
- Added a low-opacity `ContinuousRoadMudWash` over the full road length, up to 55 spaced wheel-track mud patches, and retained the existing road-only mud sample. The gravel and mud remain visible under scattered road grass, preserving route readability and road collision.
- `tests/chapter_01_runtime_validation.tscn` passes: 43k+ grass instances, 75+ map cells, imported grass texture assignment, single grass-type usage, spawn visibility, continuous terrain/walkable route, all seven tree collision variants, green tree batches, pickups and key-gated entrance.
- D3D12 Forward Mobile graphical capture passed on RTX 3050. Inspected start, mid-road and road/mud close-up. The start and forest floor are now densely covered; road grass and the muddy/gravel line are visible. Screenshots are `tests/phase03_2_accident_start.png`, `tests/phase03_2_midroad.png`, and `tests/phase03_2_road_mud_closeup.png`. Android device performance has not been measured; the denser foliage needs on-device profiling.

## Chapter 1 long-grass density increase (2026-12-08)

- Increased the same `Grass_Reeds_LOD0_Grass_Reeds_0` scatter from 43,916 to 89,682 grounded instances across the map; no alternate grass mesh was added. The road uses the same mesh with dense side coverage and a narrow muddy/gravel guide line. Grass cells are built before player control and fade by distance.
- Rechecked grass/water/4K filenames and image dimensions. `grass.glb`'s four `grass_0..3.png` maps and `grass_patches` maps are 1024×1024. No matching 4K grass texture was found. The 4K images named `House_Diffuse_4k.png` and `House_Normal_4k.png` are house textures and were not assigned to vegetation. The existing Grass/Mud/Puddles GLTF still has the previously documented missing external images.
- Runtime test passed with the 70,000+ grass-instance assertion, original grass texture check, map cell coverage, tree collisions, road walkability and progression checks. D3D12 Forward Mobile captures were rerun and inspected at spawn, mid-road, and road/mud close-up; all capture frames saved.
- The denser scene has not been profiled on Android hardware. The 4K texture request cannot be fulfilled from the currently present grass assets; use the existing correctly mapped 1K grass material until the specific 4K grass/water files are added or identified.

## Grass quality selection and scale correction (2026-12-08)

- Replaced the narrow reed mesh with the broader leaf clump shown in the user's reference: `res://assets/grass_patches.glb`, mesh `grasspatch2_grass1_0`. The original imported albedo, specular/gloss, and normal maps are retained and configured for rough, alpha-cutout vegetation; albedo tint is green-balanced.
- Kept the full-map density at 89,666 instances but corrected the previous oversized per-instance scale. Terrain clumps now use 0.56–0.88 scale plus 1.15–1.65 height factor; road clumps use 0.48–0.78 scale. A 2.2 m clear radius around the start camera prevents blades from filling the first-person view.
- Headless runtime regression passed after the mesh change. D3D12 screenshots were regenerated and inspected; the reference grass shape is visible across the start, forest and muddy road without blocking the camera. The current maps remain 1024×1024; no matching 4K grass/water map exists in the project assets.

## Complete Startup and Cinematic Intro (2026-12-09)

- F5 now launches `res://scenes/ui/SplashScreen.tscn` (3.6 seconds, skippable after initialization) and transitions to `MainMenu.tscn`; the existing Chapter 1 scene remains directly runnable with F6.
- Added a menu-world SubViewport with the real Blackwood gate, imported castle, existing stylized trees, wet-mud ground material, subdued rain, fog, warm gate lamp and rare low-cost lightning. The original pink-backed logo asset is used unchanged. Main menu includes Start, Continue, Chapter Select, Settings, Credits and Exit.
- Start requires explicit overwrite confirmation when a supported save exists. Continue validates save version and chapter path, restores inventory, chapter unlocks, settings, health and stamina, and enters the stored chapter checkpoint without replaying the intro. Existing save v1 remains readable; new saves use v2. Chapter 1 suppresses already collected pickups when continuing and writes a start checkpoint plus item progress.
- Added a true threaded loading scene that polls ResourceLoader's actual load status. It does not hold a fabricated progress timer. Settings currently apply six audio bus levels, Low/Medium/High presets, fullscreen, 30/60/90/120 FPS caps, render scale, mouse and touch sensitivity, inverted camera, subtitle visibility/size and reduced camera shake. Resolution and global brightness are omitted until they can be applied consistently across the existing varied environments.
- Added a data-driven intro timeline and Voice-bus playback for supplied recordings. Runtime-measured MP3 durations: intro_1 8.594s; intro_2 7.393s; intro_3 5.799s; the newly imported intro_4 8.046s; intro_5 17.554s; intro_6 8.281s. Total voice time 55.667s. The ending song `res://audio/music/The-Last-Vow.mp3` measures 359.999s, is registered for the Music bus and is not played in the opening/menu/gameplay.
- The imported `intro_4.mp3` has a distinct SHA-256 and 8.046 s Godot import duration (compared with 5.799 s for intro_3). It is played in sequence with the exact user-provided parcel subtitle. The recording has not been acoustically reviewed.
- Intro staged sections include the wedding/date, blackout, empty wedding hall, seven-years-later parcel/key close-up, recorded warning, moving car/road and controlled crash camera, creator/logo reveal, Chapter I title, then the existing Chapter 1 spawn with a three-second black-to-view wake and temporary movement lock. It transitions through the existing Chapter 1 scene, not a replacement forest.
- New main-menu and cinematic screenshots are saved under `tests/startup_*.png` and `tests/intro_*.png` when captured. D3D12 Forward Mobile captures run at 1152x648 on the available RTX 3050 and were inspected. They are desktop renders, not Android validation.
- `tests/startup_asset_validation.gd` passed all 20 checks for new scenes, existing gameplay scenes, original logo, supplied voice imports and the existing castle/table/bride/key/car/gate resources. Castle inspection reports one mesh, 461,176 triangles and a source-space AABB of about 75.14 x 51.80 x 79.07 m. It is used only in the menu background; its high triangle count remains a mobile optimization risk.
- Not present in the inspected asset set: a distinct parcel prop, voice recorder prop, Hariom human character, wedding hall/ceremony kit, scream/crash-specific sound, or a verified mysterious-figure character. The intro uses the existing static bride model, actual furniture/key/car/castle, camera staging and text beats; it does not substitute primitive characters or the monster for Hariom.
- Headless smoke checks for MainMenu and IntroCinematic launch with no project script errors. Import and resource validation pass. A complete headless IntroCinematic run previously advanced into the existing Chapter 1 scene. The remaining untested items are GUI menu-button interaction as a user would perform it, acoustically verified subtitles, SaveManager writes with normal Windows user permissions, and Android testing. The sandboxed Godot process cannot write its default `user://logs`; the Windows certificate-store warning is external. Do not treat those environment messages as game-script failures.

### Final startup regression and visual review (2026-12-09)

- `tests/chapter_01_runtime_validation.tscn` passed: F5 scene configuration, player grounding, pickup/objective order, key-locked entrance, barriers and vegetation.
- `tests/castle_entrance_gate_runtime_test.tscn` passed: supplied gate FBX, textures, key requirement, collisions, two-leaf opening, positional SFX and Chapter 2 crossing. `tests/house_gate_runtime_test.tscn` passed and confirms the house gate has no chapter transition. `tests/player_system_runtime_test.tscn` passed movement, flashlight pickup/toggle, key inventory and correct gate selection.
- Default-project headless launch (`--path . --quit-after 260`) exited 0; this exercised the F5 SplashScreen startup and transition without project script errors. It does not automate pressing Start/Continue or the menu settings controls. A final unskipped `IntroCinematic` headless run also completed the Chapter 1 handoff and generated the Chapter 1 tree/grass batches without project script errors.
- Graphical intro captures were rerun at 1152x648 using `tests/intro_visual_capture.tscn`, which now sets each named stage explicitly rather than relying on elapsed-time guesses. Captures: `intro_castle_establishing.png`, `intro_wedding.png`, `intro_blackout.png`, `intro_disappearance.png`, `intro_parcel.png`, `intro_recorded_warning.png`, `intro_forest_drive.png`, `intro_accident.png`, `intro_title_reveal.png`, `intro_chapter_title.png`. Existing startup captures cover splash, main menu/background, settings, chapter select and credits. The Chapter 1 graphical capture remains `phase03_2_accident_start.png`.
- Visual review confirms the castle silhouette and existing Chapter 1 forest render. The new 15-mesh decorated wedding-stage asset is now integrated into the wedding/blackout/disappearance shots. The intro remains a staged prototype rather than a finished film: Hariom/scream actor and supplied scream asset are absent, parcel and recorder models are absent, and the driving set lacks a full forest-road backdrop. The key is staged on the existing table. The supplied castle is very dark at distance. Add suitable licensed props/character assets and build/optimize an intro road set before calling cinematic art complete.
- Intro screenshots verify stage layout, not subtitle/audio synchronization. Imported audio durations were measured, but the recordings were not listened to or checked against their captions. Intro 3 and the newly re-imported intro 4 now both play; file 4 has a distinct hash, and its user-provided caption is present.
- Latest regression logs show no project script or resource parse failures. Expected host-only noise remains: Godot cannot write `user://logs` and cannot read the Windows root certificate store in this managed process. The gate integration test requests a scene transition, so Godot reports two leaked objects and one live resource at process shutdown; its assertions pass. The graphical capture runner also exits with resource cleanup warnings because it quits immediately after image capture.
- No SaveManager persistence write was claimed: the host's Godot user-data/log directory is restricted. Android controls, 30 FPS target, and mobile memory/performance remain unmeasured. The castle mesh remains approximately 461k triangles and requires mobile optimization before it is used in real gameplay.

### Android touch control settings update (2026-12-09)

- The Main Menu Settings panel now groups joystick/action size, touch look sensitivity, control opacity, dead zone, vertical inversion, sprint behavior and crouch behavior under a clear **Touch Controls** heading. Its values save through SettingsManager and can be restored independently from the other game settings.
- The in-game pause panel now includes **Touch Control Settings**, so the player can pause a running chapter and adjust those same controls without returning to the main menu. Updates apply when gameplay resumes.
- Added Windows desktop preview captures for the in-game controls panel, flashlight, interaction prompt, inventory, pause and touch settings. Actual Chapter 1 forest captures and PlayerTest layout captures are under `tests/mobile_screenshots/` at 1280×720, 1920×1080 and 2400×1080; these were visually inspected at 1280×720.
- The runtime test verifies that opening the pause settings and changing the joystick slider updates the persistent SettingsManager preference. The touch runtime regression and Chapter 1 capture passed using Godot 4.7.2, D3D12 Forward Mobile on the RTX 3050. This is desktop emulation; no phone, Android export or Android FPS test was performed.

### Android touchscreen layout and installable build (2026-12-09)

- Added an in-game touch layout editor: pause the game, open **Touch Control Settings**, enable **Edit layout**, drag the joystick and action icons, then use the on-screen **Done** control. Normalized per-control positions persist through SettingsManager and can be reset with touch defaults. Existing per-ID multitouch behavior is retained.
- Corrected the Android export preset to explicitly include runtime-loaded scenes, scripts and assets. Confirmed the package contains the Chapter 1 controller, touch controls, gate, audio registry, `intro_4`, and mobile castle resource; the earlier selected-scene-only APK omitted these dynamic dependencies.
- Added `assets/mobile/Hohenzollern_Castle_mobile_lod.glb`, generated from the preserved castle source by `tools/build_mobile_castle_lod.py`: 55,275 triangles (down from 461,176) and a 2K texture. Android uses this copy for menu, intro and distant Chapter 1 scenery; desktop retains the original castle asset. No original source asset was modified.
- Built and signature-verified the ARM64 Android debug APK at `builds/android/TheLastVow_MobileTest.apk` (394,357,343 bytes; package `com.shubham.thelastvow.mobiletest`, minimum Android API 24). It is installable as a standalone test build, not a Play Store release. `adb devices` found no connected phone, so no physical-device launch or Android performance claim is made.
- `tests/mobile_controls_runtime_test.tscn` passes desktop/headless assertions for analog movement, independent multitouch look/release, action controls, layout editing, sprint, crouch, flashlight, medical kit, inventory, pause, focus loss and cleanup. Prior GUI previews are under `tests/mobile_screenshots/`; they are desktop captures, not Android screenshots.
- Remaining build-time warnings: MonkeyTeeth's documented lower/upper-case texture URI mismatch (not in the Android dependency list), Windows root-certificate-store access, and restricted host writes to Godot's external editor settings/user logs. These are separate from APK signature verification. Physical Android input, graphics and performance still need phone testing.

### Android landscape and game classification correction (2026-12-09)

- Root cause of the phone opening in portrait: `project.godot` had `window/handheld/orientation=1`, which is Godot's portrait setting; the exported manifest confirmed `screenOrientation=1`.
- Changed orientation to Godot's sensor-landscape setting (`4`), so Android can keep landscape while the user rotates the phone to either landscape side.
- The previous manifest had `android:appCategory=0` (undefined). Set the Android export preset category to Game, so Android receives the game classification.
- The app starts at the existing splash/menu; pressing **Start** enters the existing intro timeline, including the imported narration and captions. The corrected landscape APK keeps the intro and its mobile castle LOD in the export.
- Re-exported and verified `builds/android/TheLastVow_MobileTest.apk`: manifest `screenOrientation=0xb` (Android user-landscape, allowing both landscape rotations) and `appCategory=1` (game). The debug APK signature verifies. Physical phone behavior still needs device confirmation.
