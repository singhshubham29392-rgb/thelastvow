# Phase 07.4 Resume Checklist

Updated 2026-12-09. This checklist is the handoff source of truth for Module 01 final forest expansion. Keep it current after each completed task.

## Repository recovery

- [x] Preserve `8fafaee` and verify `origin/main` was at the same commit at session start.
- [x] Inspect the active worktree before edits; retain OpenCode/Codex modifications and user assets.
- [x] Stage only Phase 07.4 source, tests, export configuration, and documentation after validation; unrelated assets/logs were left unstaged.
- [x] Commit and push focused Phase 07.4 commit `d8d2667` to `origin/main`.

## Expansion and gameplay

- [x] Keep the original Chapter 1 forest and connect the extension at Z=-125.
- [x] Add the 1.5 km extension footprint to Z=-1620, terrain collision, trail, side barriers and end cap.
- [x] Add survey cabin, quarantine roadblock/detour, four readable clue interactions, remote key search and castle approach.
- [x] Add four optional recoverable exploration loops and seven existing stylized tree variants in chunked MultiMeshes.
- [x] Add chunked existing grass asset batches and activate tree collision only near the player.
- [x] Extend HorrorDirector with spatial anchors in the extension; retain the existing cue library and stalker systems.
- [x] Stop the scripted chase scheduler from moving the stalker to a new point behind the player; preserve the actor's world position.
- [x] Remove distance-boundary despawn/respawn behavior from ordinary stalker movement; keep visibility continuous while reducing far-distance AI/collision work.
- [x] Run the monster regression with distance-boundary assertions. It passes: the stalker retains world position and visibility outside nearby AI range and remains visible when the player returns.
- [x] Validate checkpoint detour, optional loops, far boundary, terrain samples, reachable shoulder branches and stalker navigation in `expanded_forest_validation.tscn`.
- [x] Build the Four Paths crossroads as two muddy side trails with directional signage and a required marker clue before the remote key search.
- [x] Verify crossroads objective ordering in the Chapter 1 runtime test and marker/trail presence in the expansion test.
- [x] Move the cabin to the navigable shoulder; align the road-following connector and center the automated route at the doorway. Full normal route passed the cabin.
- [x] Validate stalker navigation from the original forest through the extension to the final castle approach in `expanded_forest_validation.tscn`.
- [x] Verify clue/key progression, gate unlock and actual Chapter 2 transition. Old-save migration/checkpoint restore needs a dedicated compatibility pass.
- [x] Confirm route geometry: 2,208.1 m in runtime validation, within the requested 1.5-2.5 km band.
- [x] Complete one automated normal route with real movement: 528.86 s (8.81 min), 5 visual + 2 audio + gate objective, 0 health delta, desktop p95 16.67 ms; this is simulation, not human play.
- [x] Document no human 12-18 minute playthrough was available; automated timing is reported separately.

## Horror and regression

- [ ] Meet the requested 12-18 minute normal gameplay target. Automated route is 8.81 minutes; current content still falls short. Do not add artificial waits or infer playtime from cue duration.

- [x] Run Chapter 1 runtime, expansion, monster, player, mobile controls, radio, gate, enemy and audio regressions. Final post-layout Chapter 1 and expansion tests passed.
- [ ] Verify both monster attacks, pursuit, damage, crouch-cover escape and chase clean-up across extension regions.
- [ ] Check the 58 existing anchors and 51 cues remain intact and extension anchor totals are reported separately.
- [x] Record route instrumentation: 528.86 s, 5 visual, 2 audio, 1 objective, 0 health change, p95 16.67 ms. Human counts remain unavailable.
- [x] Preserve the 58 original anchors and 51 authored cue IDs; expansion runtime registers 113 total anchors (including 55 expansion, region and optional anchors).
- [ ] Meet the 38-50 experienced Extreme horror-event target. The completed route only recorded 7 horror events (5 visual, 2 audio); event frequency/chase exposure needs more work.
- [ ] Complete alternate wrong-turn/survival automated routes and human pacing playtests. Only one normal route is measured.

## Distribution and documentation

- [x] Exclude `audio/emergency_audio.mp3` from both curated presets while retaining the development radio fallback.
- [x] Export `builds/windows/TheLastVow_Module01_Expanded.exe` and `builds/android/TheLastVow_Module01_Expanded.apk` without replacing prior builds.
- [x] Verify artifacts, Windows headless launch, APK v2/v3 signature, package identity, Game category and user-landscape orientation (both rotations).
- [x] Update the requested development, architecture, horror map, audio, asset usage and missing asset documentation, plus the final report and pacing log.
- [x] Record physical Android status: no authorized device connected; phone install/FPS/visual testing remains pending.

## Current known runtime findings

- Current route geometry is 2,208.1 m; one automated end-to-end normal route completed in 528.86 s (8.81 min). Human gameplay time remains untested.
- Earlier route geometry before curvature adjustment measured 3,279.8 m and exceeded the requested travel band.
- Earlier expansion type errors were corrected; current expansion, Chapter 1 and route tests pass. Host log, certificate-store, editor-settings and legacy texture-case warnings remain documented.
- Host warnings observed: certificate store lookup and `user://logs` write permissions. A legacy texture path casing warning also remains outside this module's scope.
- Emergency radio MP3 source/redistribution rights remain unverified; distributable presets must exclude it and use static/subtitle fallback.
- ADB reports no authorized Android device; physical installation, landscape rotation and on-device FPS remain pending.
- The zombie approach/vanish/reappear defect was traced to scripted teleport repositioning plus distance-boundary visibility/despawn state changes. Routine chase requests now require the existing stalker to be within range; far-range updates reduce AI/collision work without hiding or moving the actor. The focused behavior regression passes.

## Phase 07.5 handoff note — 2026-12-09

The active zombie no longer has LOD-driven visibility/simulation toggles during alert, chase or attack. Its active simulation range is 145 m and it is not teleported; far pursuit resolves to search. `tests/expanded_forest_validation.tscn` now asserts stable transform/visibility/physics across a vegetation LOD toggle. See `docs/PHASE_07_5_TASKS.md` for the current route-A results and remaining Phase 07.5 work.

## Phase 07.5 validation note — 2026-12-09

Three accelerated automated end-to-end routes now complete: normal 533.10s, exploration 573.88s, survival 536.93s (4x simulation), all with castle transition. The normal route records one real damage hit and medkit use; the survival route evaded four attacks. These results remain below the 12–18 minute target and are not human-tested. See `docs/PHASE_07_5_TASKS.md` for exact event counts and outstanding items. The forest chase LOD and stunned-monster collision fixes pass focused tests.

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
