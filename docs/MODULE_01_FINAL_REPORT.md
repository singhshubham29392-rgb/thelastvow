# Module 1 Final Report — THE LAST VOW, Chapter 1

Date: 2026-12-09
Scope: Chapter 1 — The Forgotten Road, plus the systems required by the Module 1 brief.
Engine: Godot 4.7.2 stable (`Godot_v4.7.2-stable_win64.exe`).

This report records only results that were actually produced on this machine. Items that need a human, a physical Android device or a signing secret are listed as **not verified**, not as passed.

## 1. Defect fixed: "monster appears but does nothing"

### Root cause

`HorrorDirector._spawn_apparition` instanced `assets/monster+insects.fbx`. That file imports a skeleton and 120,666 triangles but **zero animation clips**. Every scripted watcher, road crossing and lightning reveal was therefore a frozen statue. The active stalker already used a different, animated rig, which is why chases looked alive while ambient figures did not.

### Fix

- `scripts/horror/horror_director.gd` now instances `assets/animations/Zombie Idle.fbx` and binds `resources/enemies/zombie_animation_library.tres` (ten Mixamo clips).
- Watchers choose `phase07/walk`, `phase07/run` or `phase07/crawl`, step toward the player, cross the road or close the final metres, then leave on a timer.
- The old static FBX is kept only as a fallback when the animated rig cannot load.
- The silhouette material, mobile visibility limits and shadow settings are unchanged.

### Stalker escalation and hiding

- `scripts/enemies/forest_stalker.gd` adds a throttled hunt timer (42–68 s at Standard) that commits to a real chase instead of only trailing the player. Intensity scales speed (0.88/1.0/1.12), detection and damage.
- Crouching is now a real escape mechanic: visual detection falls from 15 m standing to 6.5 m crouched (23 m sprinting).
- During a chase, 1.35 s of crouched, out-of-line-of-sight separation beyond 5 m breaks the lock: the stalker routes to the last seen point and enters search.
- Existing flashlight stun and gate-threshold retreat remain available, giving three escapes: hide, blind, cross.

## 2. Automated verification

Commands were run headlessly against the real project. Godot exits with code 1 on teardown because of benign `ObjectDB instances leaked` / `resources still in use` warnings; results below are judged by the printed PASS/FAIL lines and final markers.

| Test | Result |
| --- | --- |
| `tests/module1_monster_behavior_test.tscn` | **PASS 17/17**, `MODULE1_MONSTER_BEHAVIOR_PASS` |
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
- a brief break in line of sight does not end a chase, but crouched separation does (chase → search);
- the live stalker navigates (moved 0.59 m in the test window), the AnimationTree drives a locomotion clip and the skeleton pose advances frame by frame;
- an attack lands real damage: 100 → 82 health.

The existing enemy test additionally proves synced attack hit frames, medical-kit healing, death screen plus retry UI and enemy disengagement on death.

### Runtime composition

`chapter_01_runtime_validation` reports:

- 58 live horror anchors across the sampled 250 m forest;
- a 28 × 28 navigation grid with 6 patrol nodes and the active stalker initialized;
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
- `builds/windows/TheLastVow_Module01.exe` — 104.1 MB
- `builds/windows/TheLastVow_Module01.pck` — 364.4 MB
- SHA-256:
  - EXE `110B8B09FF2571D452FBD704E15E7DF24076BC7671615297AA0B458773E1F91A`
  - PCK `4997E06480AEB796B875BFC724B5A0C60B2950D53ECB90FE1B132B510DCF54B9`
- Headless launch of the exported executable completed without script errors (only the host teardown leak warnings).
- The PCK was scanned for the string `emergency_audio`: **not present**.

### Android (debug test build)

- `builds/android/TheLastVow_Module01_debug.apk` — 391.2 MB
- SHA-256 `141F78FA02D86231C598817A2748215E70F6F569568FDA3C6872BE1BCE982DC7`
- `apksigner verify`: **v2 and v3 signatures valid**, one signer (Godot debug certificate).
- APK entries and exported resource payloads were scanned for `emergency_audio`: **no filename match and no binary-string match**.

### Android release build — blocked

A release export was attempted and reached `Signing release APK...`, then failed with:

```text
WARNING: Code Signing: Could not find release keystore, unable to export.
ERROR: Project export for preset "Android Mobile Test" failed.
```

No release keystore is configured in the project or editor settings. Creating/supplying one is a release-owner decision; this build must not be distributed as a store release.

### Audio boundary

`audio/emergency_audio.mp3` remains in the development project because the user directed its use, but it is excluded from both public presets:

- removed from the Android `export_files` list;
- `exclude_filter="audio/emergency_audio.mp3"` on both presets.

`CrashRadio` still plays the 32.55 s recording in development. In a distribution build the stream cannot load, so `_start_static_only_broadcast()` preserves the beat using FM static, the full subtitle `RADIO: Quarantine breach. Do not enter Blackwood.`, the story-broadcast lock and the post-radio roar.

## 4. System acceptance

| Requirement | Status |
| --- | --- |
| Monster states, navigation, both attacks, visible animation | Verified by `module1_monster_behavior_test` and `phase07_enemy_integration_test` |
| Emergency radio + exact quarantine line | Verified by `crash_radio_integration_test`; distribution fallback verified |
| Wrong-turn horror | Anchors and director pools verified at runtime; subjective quality not rated |
| Hiding / escape | Crouch detection and chase→search verified mechanically |
| Damage, health, medical kit | Attack damage, heal and death/retry verified |
| Game Over + checkpoint retry | Death path and retry UI verified; retry reloads the last checkpoint scene |
| Castle key horror sequence | Key pickup, delayed reveal, growl/stinger and apparition path implemented; key flag saved |
| Key-gated castle entrance → Chapter 2 | `castle_entrance_gate_runtime_test` verifies lock, leaves and `chapter_02` transition |
| Menu / startup / intro | Startup assets, six intro beats, intro_4 voice and parcel subtitle verified; menu loads |
| Horror presets Low/Standard/Extreme | Mapping `low/standard/high` verified in settings and UI |
| Android touch controls | Headless multitouch test verifies joystick, look, release, sprint, crouch, flashlight, medical kit, pause, focus loss |
| Performance presets Low/Medium/High | Settings manager and consumers verified; frame-rate impact not measured on device |
| Windows build | Built and headless-booted |
| Android build | Debug APK built and signature-verified; release signing blocked |

## 5. Pacing: measured result and unmet target

The live road centreline was sampled in the running chapter (`tests/module1_route_metrics.tscn`):

- Required route (start → castle gate): **401.2 m**.
- Pure walking at 4.4 m/s: **1.52 min**.
- Sprinting at 7.0 m/s: **0.96 min**.
- Even adding 48 horror beats at a conservative 2.5 s pause each: **3.52 min**.

The brief targets 12–18 min normal and 18–25 min exploration, with 38–50 horror events and 18–24 visual jumpscares. The authored content budget matches the event/jumpscare counts, but **the chapter is not long enough to reach the duration target**:

- a normal first completion is geometrically ~1.5–3.5 min of traversal plus pickup/chase time;
- the HorrorDirector fires roughly one roaming event every 12–22 s, so a 3–5 min run produces roughly 10–25 events, not 38–50;
- reaching 12+ minutes requires roughly 2.5–3 km of required travel at current speeds, or additional interactive content.

This is a level-scope gap, not a scripting bug. No playtime padding, speed reduction or fake event counter was added. A real fix needs additional authored Chapter 1 content (longer required route, more interactive objectives or a castle-approach sequence) in a follow-up content phase.

The three human end-to-end route playthroughs were **not performed**. Duration, scare pacing and mix remain unaccepted.

## 6. Not verified

- Physical Android installation, touch feel, thermals, audio loudness and FPS on a phone. No device was connected.
- Android release signing (no keystore).
- Subjective scare quality, mix balance and three human route logs.
- License/authorship metadata for the Mixamo animation pack and the remaining imported assets; `emergency_audio.mp3` rights are still unverified.
- Word-level timing of the intro_4 recording against its subtitle.

## 7. Reproduce

```powershell
$godot = "C:\Users\Shubham Singh\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"

& $godot --headless --path . "res://tests/module1_monster_behavior_test.tscn"
& $godot --headless --path . "res://tests/module1_distribution_test.tscn"
& $godot --headless --path . "res://tests/module1_route_metrics.tscn"
& $godot --headless --path . "res://tests/phase07_enemy_integration_test.tscn"
& $godot --headless --path . "res://tests/crash_radio_integration_test.tscn"
& $godot --headless --path . "res://tests/chapter_01_runtime_validation.tscn"

& $godot --headless --path . --export-release "Windows Desktop" "builds/windows/TheLastVow_Module01.exe"
& $godot --headless --path . --export-debug "Android Mobile Test" "builds/android/TheLastVow_Module01_debug.apk"
```

Benign host warnings (unwritable `user://logs`, certificate store, teardown leaks) do not affect PASS/FAIL results.
