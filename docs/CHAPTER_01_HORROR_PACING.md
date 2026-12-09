# Phase 07.3 pacing and validation record

Updated 2026-12-09. This document distinguishes implemented systems from measured playthrough results.

## Phase 07.4 expansion addendum (2026-12-09)

**Measured route:** one full automated normal route completed in 528.86 seconds (8.81 minutes). It logged 5 visual, 2 audio and 1 objective event, no health change and p95 16.67 ms on the desktop host. This confirms the gate transition but does not meet the requested 12-18 minutes. Human route timing and content pacing remain to be playtested; no delay is extrapolated from cue count.

This measured route result supersedes the following legacy Phase 07.3 paragraph that says a full route is pending.

Chapter 1 now keeps its original forest and joins 15 additional 100 m terrain chunks at Z=-125, continuing to the castle at Z=-1620. The sampled required path with quarantine detour is 2,208.1 m. New required exploration includes the survey cabin connector/map, quarantine detour/log, Four Paths crossroads marker, keeper's note and remote key search; four recoverable side loops remain optional. The crossroads clue gates the keeper-note objective. Expansion validation reports 113 anchors total at runtime (58 original plus extension/area/optional anchors), with the authored cue pool preserved.

Phase 07.3 route-distance and timing values in this paragraph are historical and superseded by the completed Phase 07.4 route measurement above.

The routine stalker no longer disappears at the AI-distance boundary or teleports behind Khushi for scripted chases. Monster behavior regression verifies stable position/visibility through range exit and re-entry. Intentional terminal retreat on death or gate completion can still hide it.

## Chapter scale and encounters

- Chapter 1 is a 250 m ÃƒÆ’Ã¢â‚¬â€ 250 m forest area with the existing curved route from the wreck near Z=+96 to the castle gate near Z=-111.
- Runtime Chapter 1 validation registered 58 spatial event anchors: wreck/key, 14 main road, 24 additional roadside, 8 side-path/dead-end, 8 deep-forest, approach and entrance anchors.
- HorrorDirector maintains 51 distinct weighted cue IDs across environment, audio, silhouette, route, key and castle contexts (31 sound, 6 apparition, 4 silence, 3 lightning, 3 crossing, 2 flashlight, 1 jumpscare, 1 car horn). The cue count is not equivalent to bespoke animated encounters.
- Five saved route beats are attached to road_02 (ambush), road_04 (crossing), road_07 (chase), road_10 (crossing), road_12 (chase request). They require the flashlight and a nearby live stalker. The director marks a beat only after the existing stalker accepts it.
- Existing wrong-turn and backtracking monitoring remains active and recoverable. Optional encounters are cooldown and view checks dependent.

## Requested pacing target

The following original Phase 07.3 measurements refer to the old short forest and are historical. The Phase 07.4 route result above supersedes them; the current automated run is 8.81 minutes, which still misses the 12-18 minute target.

Extreme is stored as `high`; a new settings profile and explicit Reset Settings use it. An existing saved preference is never silently overwritten. The development target from the Phase 07.3 brief is 38-50 total horror events in an approximately 15-minute ordinary first playthrough. The code has high-intensity frequency tuning, but the target has **not been met**: the required road centreline measures 401.2 m, which is 1.52 minutes at the 4.4 m/s walk speed and 3.52 minutes even with 48 authored beats at a 2.5 s pause each (`tests/module1_route_metrics.tscn`). Reaching 15 minutes through continuous walking alone would require about 3.96 km of required route. Added interactive/exploration content could reduce that travel requirement, but it has not been implemented or measured. This is a chapter-content gap, not a director bug.

## Monster behavior and animation

The active actor is the existing `ForestStalker` using NavigationAgent3D, the sampled forest navigation region, physics steering, the shared ten-clip Mixamo animation library, chase/search/retreat states, and two attacks with separate animation hit fractions. Moving visual encounters call the same actor. The source `monster+insects.fbx` has 120,666 triangles and no animation clips, so it is not used as an animated chaser. See `MONSTER_ANIMATION_MAP.md`.

## Tests run this pass

- `crash_radio_integration_test.tscn`: passed full stream resolution/playback, Radio-to-SFX bus and filters, subtitle setting, one-time save flag, pause/resume, end static, delayed roar and no replay.
- `phase07_enemy_integration_test.tscn`: passed both attack timing/hit outcomes, medical kit and death/retry behavior.
- `chapter_01_runtime_validation.tscn`: passed Chapter 1 runtime checks and printed 58 live anchors.
- `player_system_runtime_test.tscn`: passed player, flashlight, inventory/key and gate checks.
- `mobile_controls_runtime_test.tscn`: passed simulated joystick/multitouch/action/pause/focus checks.
- `module1_monster_behavior_test.tscn` passed 20/20: watcher animation/movement/cleanup; crouch detection and chase-to-search; live stalker activation, navigation, locomotion pose and a real 100 to 82 attack. The existing actor also accepted a crossing request, retained its collision and entered `run`.

These are automated headless runs, not human playthroughs. No complete correct-route, wrong-turn or survival route was recorded this pass. Total duration, event categories/counts, max quiet gap, chase/attack route frequencies, misses, health delta and phone FPS are therefore **not available**.

## Visual, platform and release status

This pass captured and visually inspected actual 1280Ãƒâ€”720 D3D12 Forward Mobile stalker poses: `tests/phase07_3_screenshots/stalker_idle.png`, `stalker_walk.png`, `stalker_run.png`, and `stalker_attack_secondary.png`. They show the rig in the lit forest; the close attack pose fills most of the frame at this test distance. They are pose captures, not a complete route or encounter video. Earlier forest captures/performance samples remain documented in `FOREST_HORROR_EVENT_MAP.md`. A separate `builds/android/TheLastVow_Phase07_3_ExtremeHorror.apk` was exported (410,719,538 bytes) and v2/v3 signature verification passed. `aapt2 xmltree` parsed package `com.shubham.thelastvow.mobiletest`, min API 24, target API 36, Game category value 1 and orientation 11 (user-landscape). The APK zip was inspected and contains imported `emergency_audio.mp3` (538,051 bytes) and FM radio static (136,655 bytes). The older `aapt dump badging` command failed on optional feature `android:required="false"` attributes that aapt2 exposes as string-typed; this is recorded for Android install validation. No authorized phone is connected. Both Android landscape orientations, frame pacing, touch play during combat and white-frame behavior remain device tests.

Known warnings during headless runs: host `user://logs` and editor settings are not writable, Windows certificate-store lookup fails, and Godot emits some ObjectDB/resource teardown notices after successful tests. These are recorded rather than suppressed. The emergency voice's redistribution rights remain unknown.


## Export artifact

`builds/android/TheLastVow_Phase07_3_ExtremeHorror.apk` exists at 410,719,538 bytes. Godot export completed and `apksigner verify` confirmed APK Signature v2 and v3. `aapt2 xmltree` decoded the manifest: `com.shubham.thelastvow.mobiletest`, version 0.1.0/code 1, min SDK 24, target SDK 36, appCategory 1 (Game), and screenOrientation 11 (user-landscape). The legacy `aapt dump badging` utility exited with a type error on optional Vulkan `android:required="false"` feature attributes; the manifest can be inspected with aapt2, but physical install validation is pending. `adb devices -l` lists no connected device.

- `module1_route_metrics.tscn` was run headlessly: 1,060 samples measured 401.2 m centerline, 1.52 minutes at 4.4 m/s walk speed, 0.96 minutes at 7.0 m/s sprint, and 3.52 minutes if adding 48 events at a 2.5-second player pause each. This is a geometric baseline, not a human playthrough.
- `module1_distribution_test.tscn` passed: it checks the original emergency voice is in curated Android/Windows exports, the development project resolves it, the ending song is absent from gameplay scripts, and the authored horror-content budget is within bounds.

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
