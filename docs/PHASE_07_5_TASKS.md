# Phase 07.5 Task Checklist

Updated 2026-12-09. This file is the handoff checklist for Extreme Horror gameplay finalization. Preserve earlier Phase 07.4 work and update this checklist as implementation and validation progress.

## Baseline and recovery

- [x] Read Phase 07.5 requirements and confirm baseline commits `d8d2667` and `4c260de` remain in history.
- [x] Preserve the expanded forest and existing untracked user assets/logs; do not reset or clean the worktree.
- [x] Record baseline: 2,208.1 m route, 528.86 s automated route, 5 visual + 2 audio scares, 0 health change, Chapter 2 transition passed, desktop p95 16.67 ms.
- [x] Diagnose the reported seven-event count. The route harness previously listened only for visual callbacks and a narrow set of its own sounds; it omitted the HorrorDirector's presented audio/environment events. A completed instrumented normal route counted 41 experienced events (31 director cues, 8 visual appearances, 2 additional journey audio cues), so 7 was a reporting undercount rather than the full activation count.
- [x] Add reason counters for roaming attempts, empty anchor search, cooldown rejection, cue eligibility, probability rejection, presentation failure and successfully presented director events. The measured route recorded 74 attempts, 76 cooldown blocks, 1 probability rejection, 7 presentation failures, 0 empty-anchor/no-cue failures and 37 director experiences.
- [x] Remove the long cooldown after failed roaming attempts; Extreme now retries in 2.5-4.5 seconds and successful regular events use tighter high-intensity pacing. Accessibility intensity scaling remains active.
- [x] Correct the measurement harness to collect HorrorDirector presentations, attack resolutions, quiet gaps, event rejection reasons, actor snapshots and actual transitions; the old seven-event result was incomplete instrumentation.
- [x] Add six world-resident dormant, distance-gated pursuers for the authored chase setpieces. The expansion validation confirms they are staged at the cabin, checkpoint, crossroads, key search, deep forest and castle approach.
- [x] Prevent repeated scripted re-engagement by the same actor during a chase cooldown. Assign varied opening attack clips to the key-search and castle pursuers.
- [x] Fix the staged-pursuer setup parse regression: attack clip initialization had slipped outside its loop. Godot 4.7.2 editor scan and expanded-forest validation now load the scene successfully.
- [x] Address the reported monster stop/pop behavior at vegetation LOD boundaries. Active alert/chase/attack actors now bypass far-simulation suspension, keep their world transform and visibility, and have an extended 145 m active range; distant chase state resolves to search without hiding or relocating the actor. Added an LOD-boundary regression assertion.
- [x] Re-run `tests/expanded_forest_validation.tscn`: 15 chunks, 2,208.1 m connected route, 113 anchors, cabin/crossroads/clues, collision/navigation and the new active-monster LOD assertion all pass.
- [x] Re-run `tests/phase07_enemy_integration_test.tscn`: rig, dormant activation, both animation-timed attacks, miss/damage, medkit, death/retry and retreat all pass.
- [x] Complete automated normal route A after final gameplay changes: 533.10 simulated seconds (8m 53s), 2.208 km, 17 visual appearances, 8 journey audio cues, 8 HorrorDirector presentations, 6 chase starts, 4 resolved attacks (1 hit/3 misses), 18 damage followed by medkit use, 47.46 s longest horror gap, 16.67 ms desktop p95 and successful castle transition. At 4x simulation; not human play.
- [x] Verify both attack animation paths in the focused enemy test: primary and secondary resolve at their animation hit frames; missed attacks do not damage or play success-only audio. Route A recorded one actual primary hit; no secondary route hit was observed.
- [x] Retire positional horror audio only after it is beyond its configured audible distance, preserving the three audible-player cap while releasing silent sounds left behind.
- [x] Improve normal-route horror exposure: route A recorded 44 presentation/state entries with category overlap, 17 visual appearances and 6 chase starts. The separate 10-15 audio-only goal remains short at 8 route-captured audio cues; 8 director presentations also include audio/environmental events.
- [x] Re-run focused existing enemy tests: both attack animation hit frames, missed attack, healing, death/retry, navigation, crouch-cover escape and no distance-boundary disappearance pass.
- [x] Run the horror audio integration test after positional-player cleanup changes; all registered effects, SFX routing, attenuation, cooldowns, ambience ducking and loop cleanup passed.
- [x] Verify four to six chase opportunities and attacks: route A recorded six chase starts and four resolved attacks; its hit caused 18 damage and the existing medkit was used. Route B/C results are below.
- [x] Complete wrong-turn/exploration route B over the four authored forest loop trails: 573.88 simulated seconds (9m 34s), transition passed, 19 visual appearances, 10 audio cues, 7 director presentations, 7 chase starts, 2 missed attacks, no damage, 65.93 s longest gap and 16.67 ms desktop p95. At 4x; automated only.
- [x] Complete survival route C: 536.93 simulated seconds (8m 57s), transition passed, 17 visual appearances, 8 audio cues, 9 director presentations, 6 chase starts, 4 attacks missed during escape, no damage and 47.46 s longest gap. At 4x; automated only.
- [ ] Improve cabin, quarantine, crossroads, lost-key and final-castle sequences using existing connected areas.
- [ ] Bring measured first-time gameplay toward 12-18 minutes through interactive exploration and survival, without slowing the player or extending terrain unnecessarily.
- [x] Complete normal, wrong-turn and survival end-to-end automated simulations. All three reached the castle transition; they are accelerated scripted controller routes and do not establish human fear ratings or actual first-time human duration.
- [x] Export Windows and Android Module01_HorrorFinal builds; verify Windows headless startup and Android v2/v3 signatures/manifest. Paths and hashes are recorded below.
- [x] Update Phase 07.4 checklist and development/report/event-map docs; remaining limitations recorded below.
- [ ] Create focused commit and push only the scoped implementation files; preserve unrelated untracked assets/logs.

## Constraints

- Preserve the Mobile renderer, Jolt, existing forest/clues/gates, Android controls, original intro narration and ending song.
- Keep unlicensed emergency voice audio excluded from distributable presets; retain radio static/subtitle fallback.
- No Chapter 2 development, forest rebuild, forced waiting, teleporting active monster, or fabricated test results.

## Test commands and evidence

- Godot executable: `C:\Users\Shubham Singh\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- Existing route test: `tests/expanded_playthrough.tscn` with `--route=normal|exploration`.
- Record test logs and actual route report paths here after execution.
- Android device testing is pending unless an authorized device is connected and tested.

### Phase 07.5 final measured state (supersedes earlier in-progress figures)

- Final normal route A: 533.10 gameplay seconds (8m 53s); 17 visual, 8 journey audio, 8 HorrorDirector presentations, 6 chases, 4 attacks (one actual hit, three misses), one 18-point health loss and medkit recovery, 47.46 s longest horror gap; successful castle transition.
- Final exploration route B: 573.88 seconds (9m 34s); 19 visual, 10 audio, 7 HorrorDirector presentations, 7 chases, two missed attacks, no damage; successful castle transition.
- Final survival route C: 536.93 seconds (8m 57s); 17 visual, 8 audio, 9 HorrorDirector presentations, 6 chases, four misses while evading, no damage; successful castle transition.
- Route simulations used Engine.time_scale 4 and scripted input. They do not meet the 12-18 minute goal, and do not substitute for human play or phone testing.
- Exported Windows release: `builds/windows/TheLastVow_Module01_HorrorFinal.exe` (109,168,640 bytes), SHA-256 `110B8B09FF2571D452FBD704E15E7DF24076BC7671615297AA0B458773E1F91A`. Headless startup exited successfully.
- Exported Android debug APK: `builds/android/TheLastVow_Module01_HorrorFinal.apk` (410,236,797 bytes), SHA-256 `21554DDE60960F5AB0C958089F56711952940F164CB8745ECBB9C9003ADD608B`. `apksigner` v2/v3 verification passed; manifest package is `com.shubham.thelastvow.mobiletest`, min API 24, target API 36, Game category 1, screen orientation 11 (sensor landscape). No authorized device is connected. aapt2 reports the existing missing optional `mipmap/themed_icon` file warning; export and signatures still pass.
- Focused tests passing: `tests/expanded_forest_validation.tscn`, `tests/phase07_enemy_integration_test.tscn`, and all three scripted routes. Windows and APK builds exclude `audio/emergency_audio.mp3` using the curated preset filter.
