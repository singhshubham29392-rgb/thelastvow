# Chapter 1 Forest Horror Event Map

Last updated: 2026-12-09

## Expanded forest update (2026-12-09)

The legacy forest route joins at Z=-125. The extension reaches Z=-1620 in 15 x 100 m chunks. The measured required route polyline, including the quarantine detour, is 2,208.1 m. New anchors include cabin, quarantine, crossroads, key search, deep forest and final run regions, plus 45 extension samples and four optional loops. The expansion test reports 113 active anchors total (58 original; the rest extension/area/optional). `expanded_crossroads` is a persistent clue interaction at Z=-780, required before the keeper-note clue.

The stalker continuity fix avoids distance-boundary visibility toggling and chase teleportation. The regression confirms it remains visible at its real position outside the near simulation radius and when the player returns. See `PHASE_07_4_TASKS.md` for route-test/export status.

## Coordinate source and coverage

The live Chapter 1 level spans **250 m ÃƒÆ’Ã¢â‚¬â€ 250 m** in X/Z: `[-125, 125]` on each axis. Its modeled road runs from the crash area near Z=+96 to the castle gate at Z=-111. Horror coordinates are generated from the actual `_road_center_x()` and `_terrain_height()` functions in `scripts/chapters/chapter_01/chapter_01_level.gd`; this table was emitted by the Chapter 1 runtime validation, rounded to 1 cm. Terrain Y is the trigger center, usually the terrain sample plus 0.8 m. Crash, key, gate and entrance trigger centers use their existing prop positions.

The main road curve is `54*sin((112-z)*0.046) + 8.5*sin((112-z)*0.118)`, with the existing smooth attenuation below Z=-70. All triggers stay inside the existing world walls. The table includes **58 potential anchors**, each backed by a lightweight `Area3D` sphere. The director does no per-anchor frame polling: areas notify it only when Khushi enters a trigger, and one route monitor samples movement every 0.65 seconds.

| ID | Region | X | Y | Z |
|---|---|---:|---:|---:|
| `accident_wreck` | Accident | 50.83 | 1.22 | 97.00 |
| `castle_key_discovery` | Key region | 46.83 | 1.07 | 99.00 |
| `castle_approach` | Castle approach | 0.00 | 0.68 | -103.00 |
| `castle_entrance` | Castle entrance | 0.00 | 0.68 | -113.00 |
| `road_00` | Main road | 51.32 | 0.33 | 82.00 |
| `road_01` | Whispering woods | 39.41 | 1.79 | 68.00 |
| `road_02` | Shadow region | 30.75 | 1.69 | 54.00 |
| `road_03` | Main road | -3.95 | -0.53 | 40.00 |
| `road_04` | Whispering woods | -43.30 | -1.06 | 26.00 |
| `road_05` | Shadow region | -61.15 | 0.45 | 12.00 |
| `road_06` | Main road | -38.37 | -0.55 | -2.00 |
| `road_07` | Whispering woods | -17.56 | -0.16 | -16.00 |
| `road_08` | Shadow region | 7.53 | 1.34 | -30.00 |
| `road_09` | Main road | 36.82 | 1.30 | -44.00 |
| `road_10` | Whispering woods | 63.52 | 1.56 | -58.00 |
| `road_11` | Shadow region | 44.68 | 1.16 | -72.00 |
| `road_12` | Main road | 7.22 | -1.14 | -86.00 |
| `road_13` | Whispering woods | -4.85 | 0.59 | -100.00 |
| `side_path_00` | Wrong turn | 30.06 | 2.16 | 72.00 |
| `side_path_01` | Dead-end pocket | 32.22 | 2.22 | 48.00 |
| `side_path_02` | Wrong turn | -62.97 | 1.06 | 24.00 |
| `side_path_03` | Dead-end pocket | -30.22 | 0.23 | 0.00 |
| `side_path_04` | Wrong turn | -17.80 | -0.11 | -24.00 |
| `side_path_05` | Dead-end pocket | 61.30 | 2.56 | -48.00 |
| `side_path_06` | Wrong turn | 32.78 | 0.86 | -72.00 |
| `side_path_07` | Dead-end pocket | 9.73 | 0.43 | -96.00 |
| `deep_forest_00` | Dead-end / south-west edge | -108.00 | 1.52 | 88.00 |
| `deep_forest_01` | Deep forest | 108.00 | -0.74 | 62.00 |
| `deep_forest_02` | Hidden location | -108.00 | 1.68 | 25.00 |
| `deep_forest_03` | Dead-end / east edge | 108.00 | -0.12 | -8.00 |
| `deep_forest_04` | Deep forest | -108.00 | 2.59 | -38.00 |
| `deep_forest_05` | Hidden location | 108.00 | 0.94 | -68.00 |
| `deep_forest_06` | Dead-end / west edge | -108.00 | 0.77 | -98.00 |
| `deep_forest_07` | Deep forest | 108.00 | 1.35 | -108.00 |

The existing level does not have separately modeled alternate road splines or hand-built dead-end trail meshes. `side_path_*` locations are trigger regions inside the existing navigable forest, not new trail geometry. The map boundary and the existing road are used to detect deep exploration and recoverable returns; the player is never teleported or trapped by a horror event.

## Route monitoring rules

- The route is toward decreasing Z. Progress toward the live next objective (wreck, key, or castle gate) is also sampled from Chapter 1's existing objective state.
- `offroad` requires lateral distance greater than 8.5 m from the actual road curve for 5 seconds. Small movements onto the shoulder do not qualify.
- `moving_away` requires objective distance to increase by at least 0.45 m across samples for 5 seconds.
- `backtracking` requires movement opposite the expected road direction for 4 seconds.
- A dead-end return is detected after reaching within 22 m of the existing world boundary, then moving back beyond 28 m and at least 6 m from the closest edge sample.
- Region re-entry can select a backtracking cue. Anchor, region and cue cooldowns prevent rapid repetition.
- Wrong turns remain traversable. There are no horror-only collision barriers.

## Event library and pacing

`scripts/horror/horror_director.gd` currently defines **51 distinct cue IDs** in its weighted pools (plus one runtime castle-key figure): 31 sound, 6 apparition, 4 silence, 3 lightning, 3 crossing, 2 flashlight, 1 jumpscare and 1 car-horn cue. They cover accident cues, road and forest sounds, visible figures, wrong-turn/side-region events, dead-end returns, backtracking, castle approach, lightning reveal, flashlight disturbance and short ambience reduction. These cue IDs are separate from the 58 spatial anchors and do not represent 51 unique bespoke animated scenes.

- Zone-entry opportunities are probabilistic; a region does not always play an event.
- Random roaming selects only nearby anchors within 38 m. Subtle events use approximately 24Ã¢â‚¬Å“56 seconds of global recovery; strong visual events also have a 90Ã¢â‚¬Å“180 second cooldown. Anchor cooldowns are 95 seconds by default and regions recover over 24Ã¢â‚¬Å“54 seconds.
- One figure may be visible at a time. Positional SFX are capped at six active players. The imported creature is preloaded while the startup cover is still displayed, then reused as a single pooled actor.
- Visual events require a camera view and line of sight. Candidate points are checked against a capsule-sized collision query before showing the model. No player camera rotation or damage is applied.
- The main road uses footfalls, leaves, owl/howl/growl cues, occasional crossings and silence. Deep/wrong-turn regions weight stronger cues. Empty intervals remain possible.
- The key event has the persistent flag `chapter_01_castle_key_event`. It fades the forest bed, raises the heartbeat, may dip an already-on flashlight, then gives a distant growl and a possible silhouette. It never turns on a flashlight the player turned off.
- Gate opening has the persistent flag `chapter_01_castle_gate_event`. It adds approaching footfalls and may show an unidentified figure after the existing gate animation; it does not delay the gate or Chapter 2 transition.

## Existing visual and audio resources

- Stalker source: `res://assets/animations/Zombie Idle.fbx` plus `res://resources/enemies/zombie_animation_library.tres`. This 14,934-triangle rig uses ten compatible clips; visible crossing/chase/ambush actions are routed to the one `ForestStalker` `CharacterBody3D`, which moves through the existing coarse navigation region and retains its attack/collision logic. It is not teleported to event anchors.
- `res://assets/monster+insects.fbx` is still imported as a 120,666-triangle fallback visual with no clips. It is not the active moving stalker and must not be described as an animated monster.
- Ambient watcher figures use the rigged zombie animation source and a short view-bound traversal; the dark material is applied per instance, with no new source asset edits. The figure is not identified as Hariom.
- Spatial audio uses existing `AudioManager` streams: `forest_footsteps`, `leaves`, `owl`, `wolf_howl`, `monster_growl`, `thunderstorm`, `heartbeat`, and the ambience/wind/rain layers. Player audio levels remain governed by existing buses.
- The short-silence cue reduces night ambience and wind while leaving a quiet rain bed, then restores the original Chapter 1 layer levels over about two seconds.
- Lightning is a single short, shadowless OmniLight reveal, disabled by Reduced Flashes. No volumetric fog or particle burst is added.

## Developer validation

In the Godot editor, enable **Settings Ã¢â€ â€™ Developer: forest horror debug**. The in-game overlay shows anchor count, nearest anchor, fear, off-road/backtrack state, last cue and cooldowns; translucent spheres show anchor radii. F7 hides/shows the debug display and F8 requests a nearby cue. `HorrorDirector.set_debug_seed(seed)` fixes random selection; `debug_trigger_event(cue_id)` requests a named cue, and `debug_test_wrong_turn()` requests the wrong-turn pool. These controls require the editor feature flag and the debug preference, so they are inert in release builds.

Automated Chapter 1 validation verifies the current 58 Area3D zones, unique cue IDs, registered audio keys, imported FBX geometry, actual anchor coordinates, key pickup story flag, gate integration, road collision and existing progression. This test and the gate/player/mobile/intro regression scenes passed headlessly; those assertions do not validate Android performance.

## Graphical captures and desktop measurements

The D3D12 Forward Mobile renderer was exercised at 1152 x 648 on an NVIDIA RTX 3050. Actual captured frames are in `tests/phase06_screenshots/`:

1. `01_accident_area.png`
2. `02_flashlight_on_road.png`
3. `03_main_road.png`
4. `04_main_road_figure.png`
5. `05_wrong_turn_silhouette.png`
6. `06_deep_forest_watcher.png`
7. `07_dead_end_encounter.png`
8. `08_backtracking_shadow.png`
9. `09_flashlight_disturbance.png`
10. `10_lightning_reveal.png`
11. `11_castle_key_event.png`
12. `12_castle_gate_event.png`
13. `13_touch_hud_desktop_preview.png`

The incorrect-route capture shows the imported model figure, but its dark material and dense grass make it hard to read in a still. Event placement and animation require further art review; the model has no imported clips. The HUD frame is a Windows preview, not a phone capture.

`tests/chapter_01_perf_sample.tscn` reported 723,322 average primitives, 226 draw calls and 57.3 FPS on the road view, and 733,464 primitives, 115 draw calls and 60.0 FPS at the gate. Low/Medium/High samples each reported about 733k primitives and 114Ã¢â‚¬Å“115 draw calls at 60 FPS. Low set 0.78 render scale, 70 rain particles and 36 m shadow distance. The scene contained 2,536 tree instances, 96,695 detail instances, 228 `MeshInstance3D`s and 163 `MultiMeshInstance3D`s; texture memory was 245 MB and video memory 2,885 MB. The same probe printed a 60.51 ms high-preset process monitor; this does not support a stable-CPU-frame claim even though the FPS counter remained at 60. No comparable pre-change sample was available, and these desktop numbers do not predict Android performance.

## Android artifact and test result

`builds/android/TheLastVow_Phase06_HorrorTest.apk` was exported (397,758,535 bytes). APK v2/v3 signature verification passed. Package is `com.shubham.thelastvow.mobiletest`, label `THE LAST VOW`, minimum API 24 and target API 36. `adb devices` listed no connected device, so APK installation, touch play, both phone orientations and Android FPS remain unverified. Some Godot tests emit process-exit ObjectDB/resource-use notices after exiting with code 0; no script/parse assertion failures occurred. This host also blocks Godot's external `user://logs` and editor-settings writes and cannot read the Windows certificate store.

## Known limitations

- No authored alternate trail meshes exist; the wrong-turn system responds to the navigable off-road forest and boundaries.
- `assets/monster+insects.fbx` contains no animation clips, and there is no separate face-only asset. Ambient figures no longer use it: they instance the animated Mixamo `Zombie Idle.fbx` rig and the ten-clip library, then walk/run/crawl and move. The static FBX is retained only as a fallback if that rig cannot load. An apparition can still fail its spawn-clearance checks in dense collision geometry; its audio cue still plays.
- No verified scream, crying, whisper, breathing, branch-crack, car-horn or jumpscare-stinger recording exists. Existing leaves/footsteps/growls are used as suitable cues. No replacement voice/audio has been fabricated.
- The `.fbx` package's license/credit file was not found in the asset audit; verify its licensing before release.
- Graphical key/gate frames were captured, but the mobile/Android rendering and actual phone frame rate still require device testing.

## Phase 07 audio addendum

The existing 58 spatial anchors now draw from the extended `AudioManager` registry: rare horn at the wreck, branch sounds, crying/whispers, breath stingers, screams, demonic laughter and randomized jumpscare stingers. These keep the existing event IDs, save flags and cooldowns. The stalker uses actor-attached positional locomotion and breathing loops plus animation-timed growl/roar strike cues. See `HORROR_AUDIO_MAP.md` for per-file source paths, duration, credits and license listing.

Audio manager integration and six existing gameplay regressions passed. `builds/android/TheLastVow_Phase07_AdvancedHorrorAudio.apk` exports separately and passes v2/v3 signature verification. No ADB device was connected; audio loudness, subjective sound design and phone performance require manual device review. The current female breath recording and missing body-impact/foot-contact event assets are limitations.

## Phase 07.3 route beats and crash radio (2026-12-09)

- Five unique saved road beats are attached to the actual generated anchors `road_02` (ambush), `road_04` (crossing), `road_07` (chase), `road_10` (crossing), and `road_12` (chase request). They use the existing active stalker and do not create another monster actor. The actor must be active, in range, and the player must have the flashlight; otherwise the encounter is not marked complete.
- The `crash_radio_quarantine_warning` one-time event plays at the dashboard after the wake/control transition, using the emergency recording, FM static, synchronized full-length subtitle, ambience duck, short silence and distant roar. Radio playback blocks unrelated major horror events and is paused with gameplay.
- Current runtime checks confirm radio integration and Chapter 1 spawn of 58 anchors. Exact event statistics, all beats completing on one uninterrupted route, human-rated scare quality, three-route timing, latest Android frame rate, and phone visuals are not measured here.

## Module 1 animated-apparition and hiding addendum

- The frozen-figure defect is fixed. `HorrorDirector._spawn_apparition` now uses `assets/animations/Zombie Idle.fbx` plus `resources/enemies/zombie_animation_library.tres`, with the existing near-black silhouette material and mobile visibility limits. `still` figures animate and step forward; `crossing` figures run across the road; `close`/`jumpscare` figures cover the final metres quickly. The static 120,666-triangle FBX is only a last-resort fallback.
- Crouching now hides. Visual detection falls from 15 m to 6.5 m, and a chase breaks into search when the player stays crouched, out of line of sight and more than 5 m away for 1.35 s. Sprinting still raises detection to 23 m. This adds an escape route without changing the existing flashlight stun or gate-threshold retreat.
- `tests/module1_monster_behavior_test.tscn` passes 20/20 checks (animated watcher clip/motion/despawn, 15 m Ã¢â€ â€™ 6.5 m crouch range, chaseÃ¢â€ â€™search, live navigation/animation/skeleton motion, real 100 Ã¢â€ â€™ 82 attack damage). The content guard reports 51 authored cues, 19 authored visual beats, 31 sound cues, 9 strong cues and 58 chapter anchors.

## Phase 07.5 update � 2026-12-09

- Fixed the `expanded_forest.gd` loop indentation parse failure. Godot 4.7.2 editor scan and Chapter 1 scene loading now succeed.
- Corrected monster behavior at vegetation LOD boundaries: active alert/chase/attack pursuers stay simulated and visible with a stable world transform; active range is 145 m; distant chase resolves to search without hiding or relocating the actor. Natural and scripted chases share a 72-second lock.
- Automated route A (4x simulation) completed in 547.55 gameplay seconds (9m 08s), traversed 2,208.1 m, recorded 18 visual appearances, 8 audio cues, 8 additional HorrorDirector presentations, 6 chase starts and 5 attacks (2 hits, 3 misses). Both attack clips played; the existing medkit healed the 18 damage. Gate transition succeeded; measured p95 was 16.67 ms on desktop. It is not a human playthrough.
- The route remains below the 12�18 minute goal at 9.13 minutes. Do not treat Phase 07.5 as complete. No Android performance result is available.

## Phase 07.5 route validation addendum � 2026-12-09

- Normal A: 533.10 simulated seconds (8m 53s), 2,208.1 m; 17 visuals, 8 journey audio cues, 8 additional HorrorDirector presentations, 6 chase starts, 4 attacks (1 actual hit / 3 misses), 18 health damage followed by medical-kit recovery, 47.46 s longest recorded horror gap, 16.67 ms desktop p95; gate transition passed.
- Wrong-turn/exploration B: 573.88 simulated seconds (9m 34s), 19 visuals, 10 audio cues, 7 director presentations, 7 chase starts, 2 missed attacks, no damage, 65.93 s longest gap, 16.67 ms p95; all four authored exploration loops and castle transition passed.
- Survival C: 536.93 simulated seconds (8m 57s), 17 visuals, 8 audio cues, 9 director presentations, 6 chase starts, 4 missed attacks during evasion, no damage, 47.46 s longest gap, 16.67 ms p95; castle transition passed.
- All routes used 4x accelerated Godot simulation and automated steering; they are not human gameplay sessions. The current 8m53s�9m34s results remain below the 12�18 minute goal. Horror event targets are close on total recorded categories, but visual and standalone audio counts vary below requested minimums in some routes. No APK/EXE from this phase or Android device test is claimed.
- The initial survival route failure was traced to solid signpost collision and a stunned pursuer blocking the waypoint. Trail signs now remain visual-only; flashlight stun clears only the monster's blocking collision and restores it after recovery. The script test uses the built exploration-loop mesh points and clue's actual 3.5 m interaction range.

### Phase 07.5 final measured state (supersedes earlier in-progress figures)

- Final normal route A: 533.10 gameplay seconds (8m 53s); 17 visual, 8 journey audio, 8 HorrorDirector presentations, 6 chases, 4 attacks (one actual hit, three misses), one 18-point health loss and medkit recovery, 47.46 s longest horror gap; successful castle transition.
- Final exploration route B: 573.88 seconds (9m 34s); 19 visual, 10 audio, 7 HorrorDirector presentations, 7 chases, two missed attacks, no damage; successful castle transition.
- Final survival route C: 536.93 seconds (8m 57s); 17 visual, 8 audio, 9 HorrorDirector presentations, 6 chases, four misses while evading, no damage; successful castle transition.
- Route simulations used Engine.time_scale 4 and scripted input. They do not meet the 12-18 minute goal, and do not substitute for human play or phone testing.
- Exported Windows release: `builds/windows/TheLastVow_Module01_HorrorFinal.exe` (109,168,640 bytes), SHA-256 `110B8B09FF2571D452FBD704E15E7DF24076BC7671615297AA0B458773E1F91A`. Headless startup exited successfully.
- Exported Android debug APK: `builds/android/TheLastVow_Module01_HorrorFinal.apk` (410,236,797 bytes), SHA-256 `21554DDE60960F5AB0C958089F56711952940F164CB8745ECBB9C9003ADD608B`. `apksigner` v2/v3 verification passed; manifest package is `com.shubham.thelastvow.mobiletest`, min API 24, target API 36, Game category 1, screen orientation 11 (sensor landscape). No authorized device is connected. aapt2 reports the existing missing optional `mipmap/themed_icon` file warning; export and signatures still pass.
- Focused tests passing: `tests/expanded_forest_validation.tscn`, `tests/phase07_enemy_integration_test.tscn`, and all three scripted routes. Windows and APK builds exclude `audio/emergency_audio.mp3` using the curated preset filter.

### Phase 07.5 final correction (2026-12-09)

The later completed route runs supersede the earlier 547.55-second measurement and attack counts above. Final automated route times were 533.10 s (A), 573.88 s (B), and 536.93 s (C); all reached the castle transition. The tested route remains below the requested 12-18 minutes. They were accelerated scripted simulations, not human play.

The latest exported artifacts are `builds/windows/TheLastVow_Module01_HorrorFinal.exe` and `builds/android/TheLastVow_Module01_HorrorFinal.apk`, with hashes and APK signature/manifest details in `docs/PHASE_07_5_TASKS.md`. The APK was not installed on a phone because no authorized ADB device was connected. Do not confuse these with earlier Phase 07.3 export records.
