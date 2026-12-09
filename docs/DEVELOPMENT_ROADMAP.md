# Development roadmap

## Phase 07.4 status update (2026-12-09)

- Automated normal route passed to Chapter 2 in 8.81 minutes (528.86 s); this is shorter than the requested 12-18 minutes. Recorded 5 visual + 2 audio + 1 objective event and no health change.

This completed route result supersedes any following older bullet that says route measurement is pending.

- Existing forest preserved and connected to 15 chunked extension areas reaching the castle gate; route geometry measures 2,208.1 m.
- Cabin, quarantine checkpoint/detour, Four Paths junction/marker, remote key search, deep forest, four optional loops and castle approach are implemented and runtime checked.
- The zombie pop-in/out bug is fixed and covered by monster range-boundary regression assertions.
- Complete automated route and actual 12-18 minute duration still need successful measurement. Android on-device performance and visuals remain open.
- Next: expand meaningful exploration/survival content to address the measured 8.81-minute runtime and seven logged scares, then perform human pacing and Android phone tests. The present EXE/APK is a test build.

- Exported and verified distinct Windows EXE/PCK and Android debug APK. Device install remains pending. The measured 8.81-minute run still misses the 12-18 minute pacing goal; extend content in a later pass without artificial waits.

1. Complete Phase 01 foundation and asset import review.
2. Implement first-person player controller, interaction ray, flashlight, crouch/sprint, and mobile touch controls. **In progress:** player, pickup, castle gate and desktop multitouch/action regressions pass. Physical Android testing and APK export remain.
3. Build one short greybox chapter and validate pacing, navigation, and performance on Windows and Android.
4. Establish enemy perception/chase/attack states and horror audio/lighting systems.
5. Expand chapter template through six chapters; author narrative objectives and transitions.
6. Implement inventory, clues, save checkpoints, and ending-flag tracking.
7. Build three ending sequences and narrative state checks.
8. Optimize and profile target devices; configure platform exports and accessibility settings.

Do not produce all chapters before the player loop and one representative chapter are validated.

## Active milestone

F5 launches `scenes/ui/SplashScreen.tscn`; `scenes/player/PlayerTest.tscn` remains a focused test scene. Chapter 1 has the extracted Blackwood entrance at `res://assets/gate_fbx/gate_fbx.fbx`, and the key-to-gate-to-Chapter-2 integration test passes. The remaining roadmap should focus on gameplay and visual playtesting rather than waiting for the gate model.

## Startup experience milestone (2026-12-09)

- [x] Splash â†’ menu startup replaces direct Chapter 1 launch for F5; Chapter 1 remains available with F6.
- [x] Functional main menu panels for new game, continue, chapter select, settings, credits and exit.
- [x] Threaded loading screen with engine progress.
- [x] Data-driven cinematic voice cue timeline, chapter title and existing Chapter 1 wake transition.
- [x] Resource import and desktop screenshot review for splash/menu/settings/chapter select/credits.
- [ ] Verify the complete original narration mapping against the recordings; the newly imported intro_4 parcel clip is registered and used, but its word-level subtitle timing still needs listening review.
- [ ] Add missing parcel/recorder/Hariom/wedding/crash assets or author approved non-character story props.
- [ ] Run the full unskipped intro through Chapter 1 pickups, gate, save/continue and Chapter 2 regression in a normal user-data environment.
- [x] Create a 55,275-triangle mobile castle LOD with a 2K texture; validate visual appearance and performance on Android hardware before claiming the 30 FPS target.

F5 starts at `scenes/ui/SplashScreen.tscn`. Existing forests, gate, player and managers remain the gameplay foundation. Later chapters and all three ending variations remain future work.

## Startup and intro follow-up

- [x] Add creator splash, main menu, settings/chapter/credits panels, threaded loader, intro timeline and Chapter 1 wake handoff.
- [x] Capture and inspect desktop splash/menu/intro/Chapter 1 scenes; run Chapter 1, player, castle-gate and house-gate regressions.
- [ ] Automate menu action tests for Start, Continue/no-save, Continue/valid-save, overwrite confirmation, settings persistence and exit.
- [ ] Listen to each supplied voice recording and verify subtitle wording/timing; do not present provisional cue mapping as final synchronization.
- [ ] Source appropriately licensed Hariom, parcel/recorder, wedding detail and crash/forest-drive assets; build the intro set without exposing the monster or Victor's story.
- [ ] Optimize the 461k-triangle castle for mobile/menu use and profile the startup path on Android hardware.

Latest captured frames are in `tests/startup_*.png` and `tests/intro_*.png`. They are 1152Ãƒâ€”648 D3D12 desktop images, not Android results. The wedding and drive sequences remain visually incomplete pending the assets above.


## Android test build status (2026-12-09)

- [x] Build and signature-verify an ARM64 Android debug APK using Godot 4.7.2 export templates.
- [x] Include runtime-loaded startup, intro, Chapter 1, touch-control, gate and audio dependencies.
- [x] Add an in-game layout editor for moving touchscreen controls during play.
- [ ] Install and play on an Android device. No ADB device is connected in this environment.
- [ ] Measure Android frame rate and tune from real device results; the 30 FPS goal remains unverified.

APK: `builds/android/TheLastVow_MobileTest.apk` (debug-signed sideload build, approximately 377 MiB). Android uses the 55,275-triangle castle LOD; the 461k-triangle source remains for desktop.

## Phase 06 - Forest horror (2026-12-09)

- [x] Build HorrorDirector with 34 terrain/road-derived spatial anchors and 42 distinct weighted cue IDs across road, optional forest, dead-end, backtracking, key and castle regions.
- [x] Add route exploration state, cooldowns, one-shot saved story cues, fear/heartbeat, ambience silence, positional existing audio, flashlight disturbances, lightweight lightning reveals and mobile-aware horror settings.
- [x] Integrate without changing existing pickup objective order, gate lock/animation, Chapter 2 transition, player controls or HouseGate responsibilities.
- [x] Run Chapter 1, Blackwood gate, HouseGate, PlayerTest, mobile multitouch and intro_4 regressions; capture/inspect 13 Windows Forward Mobile frames.
- [x] Export and signature-verify a separate debug APK: `builds/android/TheLastVow_Phase06_HorrorTest.apk`.
- [ ] Review/adjust monster silhouette scale and placement in gameplay; it is visible in the wrong-turn desktop capture but can be hidden by dense foliage, and the supplied model has no clips.
- [ ] Listen for/source licensed scream, crying, whisper, breathing, branch crack, car horn and stinger sounds; verify the monster source license.
- [ ] Install on a physical Android phone, exercise mobile horror events in both landscape rotations, and profile frame pacing before setting Android quality defaults.

Desktop sample results and their limits are recorded in `FOREST_HORROR_EVENT_MAP.md`. Windows FPS samples do not verify the Android 30 FPS target.

## Android usability follow-up (2026-12-09)

## Phase 07 â€” Active monster in Chapter 1 (2026-12-09)

- [x] Import/audit all ten `assets/animations` FBXs and verify the common skeleton and animation track paths.
- [x] Compile all ten clips into one AnimationLibrary and use one zombie rig in a reusable Chapter 1 enemy scene.
- [x] Add a low-cost sampled terrain navigation region, delayed stalker, perception, two animation-synchronized attacks, escape/retreat, player death/retry, fear/audio and flashlight hooks.
- [x] Run enemy, full Chapter 1, player, touch controls, castle gate and house gate regressions; capture/inspect rendered Windows Forward Mobile poses.
- [x] Export a new Phase 07 debug APK and verify its signature, package, Game category, and landscape manifest.
- [ ] Test the APK on a physical Android device. Phone performance and touch behavior during a chase remain unmeasured.
- [ ] Verify the creator/license terms for the new animation pack and test enemy path recovery in dense trees and optional off-road regions.

- [x] Default a fresh Android install to Low graphics, 30 FPS and 0.72 render scale; reduce distant detail, rain and mobile shadow work in Low mode.
- [x] Make the in-game touch layout editor visible and reachable on landscape screens; its action resumes directly into drag mode and saves each layout position on Done.
- [x] Use a dark project clear color to prevent white fallback frames during scene/render startup.
- [ ] Install the updated APK on the reported phone; verify that the white display event is gone, drag controls, and measure frame pacing. The host cannot reproduce the phone issue.

## Phase 07 audio addendum

- [x] Register/import 14 added MP3 files; connect source-verified cues to HorrorDirector/stalker and keep the unknown-source emergency candidate audition-only.
- [x] Add positional loops, stinger variants/cooldown, transient ambience ducking, audio audition scene and integration tests.
- [x] Verify audio, enemy, Chapter 1, player, touch, castle entrance and HouseGate regressions.
- [ ] Manually audition/tune the new sounds on desktop and Android; validate female breath assignment, exact footfall sync, and loudness with device speakers.
- [x] Export and signature-verify the separate advanced-horror-audio Android APK; the standalone signed build is under `builds/android/`.

See `HORROR_AUDIO_MAP.md` for source/credit records, cue mapping, test results and missing audio requirements.

## Phase 07.3 â€” Extreme Horror implementation follow-up (2026-12-09)

- [x] Keep saved intensity preferences and set Extreme/`high` as the fresh-install default; explicit reset also uses that development-test default.
- [x] Add five saved main-road encounter opportunities that hand off crossing, ambush and chase actions to the existing animated stalker.
- [x] Integrate the requested emergency radio voice, existing FM static, subtitle, radio-style bus filtering, ambience suppression, one-time save flag and delayed roar.
- [x] Re-run radio integration, enemy animation/attack, full Chapter 1, player and Android multitouch headless regressions.
- [ ] Measure three complete playthrough routes and confirm the 15-minute / 38â€œ50-event Extreme target with human play.
- [x] Export the distinct Phase 07.3 APK and inspect signature/package/category/orientation metadata.
- [ ] Install and test it on a physical phone.
- [ ] Capture and inspect new encounter gameplay video/screenshots.

These automated passes are not a Phase 07.3 acceptance sign-off; see `CHAPTER_01_HORROR_PACING.md` for the exact limits.
