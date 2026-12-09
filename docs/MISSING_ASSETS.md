# Missing assets and dependencies

The original project asset tree remains intact. Unity `Library/` cache data remains excluded from export and has not been deleted.

## Phase 07.4 notes

- Public distribution rights for `res://audio/emergency_audio.mp3` remain unverified; it remains excluded from both curated presets. Test builds must retain the existing static/subtitle fallback.
- No missing model was required for the crossroads/cabin/checkpoint expansion; it uses already integrated game assets and materials.
- Physical Android testing remains unavailable in this session and is not claimed.
- The remaining Godot texture case mismatch (`res://assets/textures/texture_diffuse.png` vs actual `res://assets/Textures/texture_diffuse.png`) is a portability issue outside this expansion's modified assets.

## Chapter 1 assets

- There is no dedicated flashlight prop model. `scenes/interactables/FlashlightPickup.tscn` uses a small Godot-native visual and grants the camera-mounted light.
- There is no medical kit model. `scenes/interactables/MedicalKitPickup.tscn` uses a small Godot-native kit visual and the existing collectible interaction.
- No suitable abandoned house model has been selected. The castle key is placed by the crash wreck until a house environment asset is chosen.
- The house gate `res://assets/bab.fbx` is present and separate from the castle entrance.

## Blackwood castle gate source

- The extracted model is present at `res://assets/gate_fbx/gate_fbx.fbx` (the archive is not required at runtime). Its extracted diffuse and normal maps are in `res://assets/gate_textures/textures/`.
- The gate scene uses that model: `res://scenes/interactables/CastleEntranceGate.tscn`. Its integration test passes for locked state, key requirement, collision, two-leaf animation, SFX, and Chapter 2 crossing.
- `Gate Details.txt` allows commercial use with credits but provides no creator name, source URL, or exact attribution. Obtain and record those before release.
- The gate opening MP3 is `res://audio/soundreality-large-metal-gate-door-knocking-544742.mp3` and is registered as `castle_gate_open` on the existing SFX bus.

## Other import dependencies

- Blender and texture dependencies may vary for `.blend`, FBX, OBJ, and GLTF assets; validate each source before chapter use.
- Unity scenes, prefabs, shaders, animator controllers, and Unreal `.uasset`/`.umap` files are not directly usable Godot resources. Export interoperable source files and recreate engine-specific behavior in Godot.
- Source attribution for the castle gate remains the only known licensing information gap for the currently integrated Chapter 1 assets.

## Known non-blocking import warning

`MonkeyTeeth.blend` contains an embedded URI for `res://assets/textures/texture_diffuse.png`, while the preserved file is `res://assets/Textures/texture_diffuse.png`. Godot warns about this casing mismatch on editor scans. The asset is not needed for Chapter 1; its original source remains untouched.

## First-person presentation gap

- No compatible semi-realistic first-person hands and flashlight-in-hand model are currently integrated. The gameplay flashlight is a camera-mounted light and pickup; this supports the beam/toggle gameplay but has no visible held prop.
- `res://assets/psx-first-person-arms-free-game-assets/arms_rig.glb` is present as a possible source, but it is PSX-styled and has not been used because it conflicts with the current forest art style. It requires a deliberate art decision before integration.
- The Chapter 1 graphical captures in `res://tests/phase03_1_*.png` therefore show no visible hands or flashlight body. A matching rigged hands/flashlight asset or a custom first-person model is still needed.

## Phase 03.2 art review

- `res://assets/low_poly_tree_scene_free.glb` contains two usable textured green tree groups. They are now extracted and used as tall Chapter 1 canopy trees; the source demo also contains unrelated ground/water geometry and blank surfaces, which are deliberately excluded.
- No dedicated low-poly fern, leaf litter, or moss patch scene was confirmed. `tree_with_ferns_and_moss.glb` is a very large combined scanned tree asset, not a modular forest-floor foliage kit. The generated grass/bush/soil assets remain available, but some captured ground areas still look sparse and need further art direction.
- The source `Hohenzollern_Castle.blend` is a high-triangle asset. The current gate captures do not show a readable distant castle silhouette; optimize this source into a lightweight skyline mesh before relying on it behind the entrance.
- The newly added `res://assets/Grass,+Mud,+and+Puddles.gltf` references missing image dependencies (the original GLTF is preserved): `res://assets/textures/mat1_c.comb.png`, `res://assets/textures/mat1_g.comb.png`, `res://assets/textures/mat1_n.jpg`, `res://assets/textures/mat1_r.jpg`, `res://assets/textures/mat0_c.jpg`, `res://assets/textures/mat0_g.comb.png`, `res://assets/textures/mat0_n.jpg`, and `res://assets/textures/mat0_r.jpg`. Its `Group2` geometry is usable with the project's existing mud texture resource, but its original maps are not repaired.
- `res://assets/psx-first-person-arms-free-game-assets/arms_rig.glb` has 52 bones and 18 clips, but its visible poses produce detached forearms and it has no flashlight prop. It is not attached to the player camera. A style-matched hand and flashlight model is still required for a convincing first-person viewmodel.

## Startup cinematic assets not found or not verified (2026-12-09)

- **Resolved 2026-12-09:** the user imported a new `audio/voice/intro_4.mp3`; its SHA-256 now differs from `intro_3.mp3`. The timeline plays both clips in order. The supplied subtitle for intro 4 is displayed during the parcel beat. Audio has not been listened to acoustically.
- A decorated wedding stage set was found at `res://assets/traditional_wedding_stage_decoration.glb` and is now used in the intro. A complete wedding hall interior, Hariom human character/model, parcel prop, voice recorder prop and wedding rings are still absent. No monster is presented as Hariom.
- No verified scream or car-crash impact asset was found in the current named audio registry. Existing thunder, rain, suspense and wind are reused, and the crash is presented with camera/car motion rather than an unverified impact recording.
- No verified mysterious figure model was found. The driving beat uses camera/headlight perspective and controlled car movement, with identity hidden; add a suitable source before depicting a figure.
- No verified cinematic hand/flashlight viewmodel is added; Chapter 1 retains its existing functional pickup and camera-mounted flashlight.
- Castle source import succeeds, but it is 461,176 triangles in one mesh and needs an optimized mobile background LOD/impostor before Android acceptance.
- Android device screenshots, touch UI testing, sustained frame-time profiling, and normal-permission save-write testing have not been performed. The complete unskipped intro-to-Chapter-1 sequence was run headlessly; manual GUI menu-button testing remains.
# Startup / cinematic gaps verified 2026-12-09

- **Hariom human character:** none identified. Do not use the monster asset as Hariom. Use an approved human model or silhouette setup that preserves the mystery.
- **Parcel and voice recorder props:** neither model is present in the inspected assets. The current intro frames the existing castle key on the available table; it does not show a parcel or recorder model.
- **Wedding environment detail:** no wedding hall/decor kit, rings, flowers or wedding-photo prop was found. Current staged room uses the existing table/chairs and static bride; there is no Hariom actor.
- **Dedicated scream/crash audio:** no verified scream or car-impact recording was identified. Do not claim these beats have their intended sound effects.
- **Intro forest road environment:** the controlled car/headlight shot currently does not include a complete forest roadside set. Existing Chapter 1 forest assets are available but have not been assembled into a dedicated, lightweight intro driving stage.
- **Voice and subtitle verification:** all six MP3 imports load. Intro 4 has a distinct imported file and the user-provided subtitle. The recordings have not been listened to for word-level subtitle synchronization.
- **Mobile readiness:** castle source is 461,176 triangles. Android testing and performance measurements are missing; optimize before mobile deployment.
- **Asset licensing:** creator/license attribution for the downloaded Driveway Gate Old package remains incomplete; verify source terms before distribution.

### Phase 06 forest horror asset gaps (2026-12-09)

- `res://assets/monster+insects.fbx` imports as a usable 120,666-triangle skeleton model, but contains no animation clips. The source package has no verified license/credit record in the project; verify distribution rights. Scripted figure events use the dark silhouette and transform crossing, not imported animation.
- No verified recordings were found/registered for scream, crying, whispering, breathing, branch crack, car horn or a short jumpscare stinger. The implementation reuses registered footsteps, leaves, owl, wolf howl, monster growl, thunder, heartbeat and ambience. Do not treat these stand-ins as the missing recordings.
- No separate face-only creature asset or animation-ready low-poly horror actor is present. The incompatible Unreal `FleshMutantMonster` package is not loaded by Godot. The Unity `Necromanser+unity` resources are also not treated as native Godot scenes.
- No alternate road/trail meshes or hand-authored dead-end path geometry were found in the existing Chapter 1 level. Its forest ground is navigable within the existing boundary collision; horror anchors cover alternate forest pockets and edge-return situations without adding forced walls.
- The Phase 06 encounter screenshots were captured and inspected on a Windows desktop using D3D12 Forward Mobile; see `tests/phase06_screenshots/`. These are not Android screenshots. No authorized Android device was connected, so physical install, touch behavior and Android FPS remain untested. The new debug APK is `builds/android/TheLastVow_Phase06_HorrorTest.apk`.

### Phase 07 active monster assets and validation gaps (2026-12-09)

- All ten user-added `res://assets/animations/*.fbx` imported successfully and share a 72-bone Mixamo skeleton. Their clips are present in `res://resources/enemies/zombie_animation_library.tres`; the original source pack's creator/license attribution was not supplied or verified. Confirm distribution rights before public release.
- No dedicated monster attack, pain, death, breathing, scream, or jumpscare sound was identified in the existing registry. The stalker uses the registered `monster_growl` sparingly and does not fabricate creature audio.
- The imported zombie character contains 14,934 triangles and one material/texture. It is usable in desktop and Mobile renderer captures, but Android device memory/frame-time testing has not been performed.
- Its navigation surface is generated as a coarse 28 Ã— 28 terrain grid; tree/rock avoidance uses simple physics steering rather than an obstacle-carved navigation bake. Inspect pathing around dense trunks and off-road dead ends during phone/desktop play.
- Physical Android install, both Android landscape orientations during monster encounters, and on-device frame pacing remain unverified.

### Phase 07 horror audio addendum update (2026-12-09)

The prior Phase 06 note that no recordings existed for crying, whispers, breathing, branch break, horn or jumpscare stingers is superseded: 14 new MP3s were added across two arrivals, imported, registered and connected to suitable rare events. See `HORROR_AUDIO_MAP.md` for exact paths, durations, source credits and tests.

Still missing: a short creature-specific breath recording (the supplied 17.66 s breathing file is explicitly female human breathing and requires listening review before release), a short flesh/body impact for confirmed hits, and animation foot-contact markers or individual step clips for exact left/right synchronized monster footsteps. Audition/listen quality and Android speaker loudness have not been manually validated. No source MP3 carries license metadata locally; source listing pages are documented, and terms should be rechecked before release.


### Newly arrived audio review (2026-12-09)


`res://audio/freesound_community-fm-radio-static-82334.mp3` imported, registered and used as a rare distant hidden-forest radio-interference cue; source attribution is caculo (Freesound), listed on Pixabay under its Content License.
`res://audio/emergency_audio.mp3` imports as a 32.55-second MP3 and is used as the user-requested crash-radio voice in the development project only. The filename and user direction identify its intended quarantine-warning content, but creator/source and distribution rights are absent from project metadata and must be confirmed before public/commercial release. It is explicitly excluded from the curated Android and Windows export presets; those builds fall back to FM static plus the synchronized quarantine subtitle. The existing `res://audio/freesound_community-fm-radio-static-82334.mp3` supplies start/end crackle and optional signal-lost static; no separate broken-radio recording was found. The crash car is a baked model with no separable headlight Light3D, so automatic headlight flicker is unavailable without adding/editing the car setup. See `HORROR_AUDIO_MAP.md`.
