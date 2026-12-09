# Module 1 Final Report â€” THE LAST VOW, Chapter 1

Date: 2026-12-09
Scope: Chapter 1 â€” The Forgotten Road, plus the systems required by the Module 1 brief.
Engine: Godot 4.7.2 stable (`Godot_v4.7.2-stable_win64.exe`).

This report records only results that were actually produced on this machine. Items that need a human, a physical Android device or a signing secret are listed as **not verified**, not as passed.

## Phase 07.4 recovery update (2026-12-09)

**Final route update:** one automated normal route completed in 528.86 seconds (8.81 minutes), opened the gate and physically transitioned to Chapter 2. It recorded 5 visual events, 2 audio events, 1 gate objective, no health delta, and desktop p95 frame time 16.67 ms. The 2.208 km path is within the requested geometry band, but 8.81 minutes is below the 12-18 minute target. This is automated simulation, not human playtesting. The castle trigger was lowered/widened to overlap a grounded capsule, and its scene switch is deferred after the physics callback. The updated gate regression confirms a real overlap.

This final route result supersedes the older pending-route statement later in this section.

**Build verification:** `builds/windows/TheLastVow_Module01_Expanded.exe` (109,168,640 bytes) and its required PCK (382,087,632 bytes) exported; the Windows executable launched headlessly for 3 frames without project script errors. `builds/android/TheLastVow_Module01_Expanded.apk` (410,228,605 bytes) exported. `apksigner` verified Signature v2 and v3 with one Godot debug signer. `aapt` reports package `com.shubham.thelastvow.mobiletest`, app label `THE LAST VOW`, target API 36, Game category, and `screenOrientation=11` (`userLandscape`, supporting both landscape rotations). A binary scan found no `emergency_audio` string in the Windows PCK or Android APK. No phone was connected, so installation/device testing is pending. Android export reported the template resource warning for missing `mipmap-anydpi-v26/themed_icon.xml`; the APK was signed and produced, but launcher-resource appearance should be checked on-device. Legacy `aapt` also could not parse an optional `android:required` field; `aapt2`/manifest inspection confirmed the package metadata.

The active repository remains at `8fafaee` with the in-progress worktree preserved. The extension now includes the existing forest plus 15 connected 100 m chunks to Z=-1620, a 2,208.1 m sampled required path, cabin, quarantine detour, Four Paths crossroads, remote key search, four optional loops and the final castle approach. The Four Paths trail and marker clue are part of objective progression before the remote key search. Runtime checks passed for the 15 chunks, boundaries, terrain support, checkpoint detour, grass batches, spatial tree collisions, 113 current HorrorDirector anchors and stalker navigation.

The reported zombie pop-in/out defect came from chase requests teleporting the sole stalker behind Khushi plus distance-boundary visibility/dormant transitions. Routine chase requests now use the actual stalker only when it is already in range. Far distance suspends nearby AI/collision work while preserving actor transform and visibility. `module1_monster_behavior_test.tscn` passes both out-of-range continuity assertions, plus movement, locomotion animation, attack damage and scripted crossing.

`chapter_01_runtime_validation.tscn`, `expanded_forest_validation.tscn`, `module1_monster_behavior_test.tscn`, distribution, player, mobile control, radio, castle entrance, house gate, enemy and audio integration tests passed in this session. One full automated route attempt stalled because the test steered sideways through the cabin wall; the route harness now follows the existing cabin connector and returns to the road. Its rerun is pending. A 12-18 minute route is not yet proven. The 2.208 km metric is geometry only, not a measured complete playthrough duration. Host-side warnings remain for Godot `user://logs`/editor-settings writes, Windows certificate-store lookup and a legacy texture case mismatch. No authorized Android phone is connected. Phase 07.4 exports and focused Git commit/push remain pending.

## 1. Defect fixed: "monster appears but does nothing"

### Root cause

`HorrorDirector._spawn_apparition` instanced `assets/monster+insects.fbx`. That file imports a skeleton and 120,666 triangles but **zero animation clips**. Every scripted watcher, road crossing and lightning reveal was therefore a frozen statue. The active stalker already used a different, animated rig, which is why chases looked alive while ambient figures did not.

### Fix

- `scripts/horror/horror_director.gd` now instances `assets/animations/Zombie Idle.fbx` and binds `resources/enemies/zombie_animation_library.tres` (ten Mixamo clips).
- Watchers choose `phase07/walk`, `phase07/run` or `phase07/crawl`, step toward the player, cross the road or close the final metres, then leave on a timer.
- The old static FBX is kept only as a fallback when the animated rig cannot load.
- The silhouette material, mobile visibility limits and shadow settings are unchanged.

### Stalker escalation and hiding

- `scripts/enemies/forest_stalker.gd` adds a throttled hunt timer (42â€œ68 s at Standard) that commits to a real chase instead of only trailing the player. Intensity scales speed (0.88/1.0/1.12), detection and damage.
- Crouching is now a real escape mechanic: visual detection falls from 15 m standing to 6.5 m crouched (23 m sprinting).
- During a chase, 1.35 s of crouched, out-of-line-of-sight separation beyond 5 m breaks the lock: the stalker routes to the last seen point and enters search.
- Existing flashlight stun and gate-threshold retreat remain available, giving three escapes: hide, blind, cross.

## 2. Automated verification

Commands were run headlessly against the real project. Godot exits with code 1 on teardown because of benign `ObjectDB instances leaked` / `resources still in use` warnings; results below are judged by the printed PASS/FAIL lines and final markers.

| Test | Result |
| --- | --- |
| `tests/module1_monster_behavior_test.tscn` | **PASS 20/20**, `MODULE1_MONSTER_BEHAVIOR_PASS` |
| `tests/module1_distribution_test.tscn` | **PASS 9/9**, `MODULE1_DISTRIBUTION_PASS` |
| `tests/phase07_enemy_integration_test.tscn` | **PASS 15**, `PHASE07_ENEMY_INTEGRATION_PASS` |
| `tests/crash_radio_integration_test.tscn` | **PASS 17**, `CRASH_RADIO_INTEGRATION_PASS` |
| `tests/chapter_01_runtime_validation.tscn` | **PASS**, `CHAPTER_01_RUNTIME_PASS` |
| `tests/player_system_runtime_test.tscn` | **PASS**, `PLAYER_SYSTEM_TEST_PASS` |
| `tests/mobile_controls_runtime_test.tscn` | **PASS**, `MOBILE_CONTROLS_TEST_PASS` |
| `tests/castle_entrance_gate_runtime_test.tscn` | **PASS**, `CASTLE_ENTRANCE_GATE_TEST_PASS` |
| `tests/house_gate_runtime_test.tscn` | **PASS**, `HOUSE_GATE_TEST_PASS` |
| `tests/intro_4_cue_runtime_test.tscn` | **PASS**, `INTRO_4_RUNTIME_PASS` |
| `tests/phase07_audio_integration_test.tscn` | **PASS 30**, all registry streams and routing |
| `tests/startup_asset_validation.gd` (`--script`) | **0 failures**, `STARTUP_ASSET_VALIDATION` |

The monster behavior test proves, in the running chapter:

- the ambient watcher loads the ten-clip library, plays `phase07/walk`, visibly moves and despawns;
- standing detection is 15 m, crouch detection is 6.5 m;
- a brief break in line of sight does not end a chase, but crouched separation does (chase â†’ search);
- the live stalker navigates (moved 0.59 m in the test window), the AnimationTree drives a locomotion clip and the skeleton pose advances frame by frame;
- an attack lands real damage: 100 â†’ 82 health;
- a scripted road beat hands a crossing to the existing actor without creating another monster, keeps its collision active and plays `run`.

The existing enemy test additionally proves synced attack hit frames, medical-kit healing, death screen plus retry UI and enemy disengagement on death.

### Runtime composition

`chapter_01_runtime_validation` reports:

- 58 live horror anchors across the sampled 250 m forest;
- a 28 Ãƒâ€” 28 navigation grid with 6 patrol nodes and the active stalker initialized;
- terrain/player grounding, wreck pickup order, key-gated entrance, collision barriers and instanced vegetation;
- 172/172, 210/210 and similar tree-collision batches, 89,666 visible grass instances, 36 fallen branches.

### Authored content budget

`module1_distribution_test` reports:

- **51 unique authored cue IDs**: 31 sound, 6 apparition, 4 silence, 3 lightning, 3 crossing, 2 flashlight, 1 jumpscare, 1 car horn.
- **19 authored visual beats**: 13 pool cues plus 5 saved road beats (`road_02/04/07/10/12`) plus the castle-key reveal.
- **9 strong cues**.
- 58 chapter anchors, 5 saved route beats, 3 chase requests and 2 road crossings.
- Chapter 1 gameplay never references the ending song.
- Chapter 2 destination scene exists.

## 3. Distribution builds

### Windows Desktop (release)

- Preset added to `export_presets.cfg` (`Windows Desktop`, x86_64, curated resource list).
- `builds/windows/TheLastVow_Module01.exe` â€” 104.1 MB
- `builds/windows/TheLastVow_Module01.pck` â€” 364.4 MB
- SHA-256:
  - EXE `110B8B09FF2571D452FBD704E15E7DF24076BC7671615297AA0B458773E1F91A`
  - PCK `4997E06480AEB796B875BFC724B5A0C60B2950D53ECB90FE1B132B510DCF54B9`
- Headless launch of the exported executable completed without script errors (only the host teardown leak warnings).
- The PCK was scanned for the string `emergency_audio`: **not present**.

### Android (debug test build)

- `builds/android/TheLastVow_Module01_debug.apk` â€” 391.2 MB
- SHA-256 `141F78FA02D86231C598817A2748215E70F6F569568FDA3C6872BE1BCE982DC7`
- `apksigner verify`: **v2 and v3 signatures valid**, one signer (Godot debug certificate).
- APK entries and exported resource payloads were scanned for `emergency_audio`: **no filename match and no binary-string match**.

### Android release build â€” blocked

A release export was attempted and reached `Signing release APK...`, then failed with:

```text
WARNING: Code Signing: Could not find release keystore, unable to export.
ERROR: Project export for preset "Android Mobile Test" failed.
```

No release keystore is configured in the project or editor settings. Creating/supplying one is a release-owner decision; this build must not be distributed as a store release.

### Audio boundary

`audio/emergency_audio.mp3` is excluded from both curated exports because redistribution rights remain unverified. CrashRadio retains static/subtitle fallback in distributable builds; the developer project still resolves the original source recording. This corrects the older Phase 07.3 inclusion note above.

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
