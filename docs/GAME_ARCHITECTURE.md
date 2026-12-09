# Game architecture

## Phase 07.4 expanded Chapter 1

`chapter_01_level.gd` constructs and awaits `ExpandedForest` before restoring a saved checkpoint, creating the existing `ExpandedJourney` recorder and accepting player input. `ExpandedRoute` is the shared world-coordinate contract for extension road, drainage detour, region labels and route metrics. `ExpandedForest` builds 15 spatial chunks, existing stylized tree/grass MultiMeshes, nearby chunk collision, cabin, quarantine barrier/detour, Four Paths junction, clue Areas and optional loops. Clue IDs persist through existing `GameManager.horror_flags` and SaveManager. The Four Paths marker gates the following clue objective.

`ExpandedJourney` records actual elapsed game time and events. It must be used for end-to-end route measurements; route distance divided by player speed is only geometry. `ForestStalker` remains a single actor. Scripted chase requests no longer reposition it. Outside the nearby radius, visibility and world transform remain stable while collision and AI work are limited; terminal death/gate retreat remains intentional.

## Project configuration

Existing Godot 4.7 Mobile renderer and Jolt 3D physics settings are retained. F5 starts `scenes/chapters/chapter_01/chapter_01.tscn`; `scenes/player/PlayerTest.tscn` remains a technical test entry and the asset yard remains available at `scenes/environment/AssetShowcase.tscn` through `scenes/foundation_test.tscn`.

## Runtime services

- `GameManager`: chapter/session/ending state and signals.
- `SceneManager`: guarded scene changes and transition signals.
- `AudioManager`: path registry, ambience fades, one-shot SFX, and positional SFX.
- `SaveManager`: versioned JSON in `user://savegame.json`.
- `SettingsManager`: audio bus levels and window mode, persisted in `user://settings.json`.

Services are autoloads. SaveManager depends on GameManager and SettingsManager; SettingsManager uses AudioServer. Other systems should subscribe to signals or call narrow public methods. Avoid manager-to-manager back references beyond these persistence calls.

## Folders

`scenes/player`, `scenes/enemies`, `scenes/environment`, `scenes/interactables`, `scenes/chapters/chapter_01` through `chapter_06`, `scenes/ui`, `scenes/cinematics`, `scripts/autoload`, `scripts/managers`, `scripts/player`, `scripts/enemies`, `scripts/interactables`, `resources`, `materials`, `shaders`, `tests`, and `docs` are the intended boundaries. Assets remain under existing `assets/` and `audio/` directories.

## Input actions

Desktop actions in `project.godot`: `move_forward`, `move_backward`, `move_left`, `move_right`, `sprint`, `crouch`, `jump`, `interact`, `flashlight`, `inventory`, `pause`. Keep gameplay reading Input actions so Android virtual controls can call `Input.action_press/release` without changing player code.

## Castle gate interaction

## Player and pickups

`scenes/player/Player.tscn` is the shared `CharacterBody3D` controller. It reads the existing InputMap for movement, sprint, crouch, jump, interact, and flashlight. A center ray targets layer 2 interactables. Android receives an analog virtual joystick, independent touch-ID camera drag and contextual action icons while Windows uses captured mouse look. The Main Menu and in-game pause menu expose Touch Controls settings for sensitivity, joystick/action size, opacity, dead zone, vertical inversion, sprint and crouch behavior. SettingsManager saves changes and the active HUD applies them on resume. The flashlight is acquired as an inventory item and toggles its `SpotLight3D`; the HUD uses the existing THE LAST VOW logo asset.

`scenes/player/PlayerTest.tscn` starts a clean technical session with the player, pickups, repaired environment samples, and the castle entrance. The playable Chapter 1 scene is `scenes/chapters/chapter_01/chapter_01.tscn`; it builds the forest route, wreck, required item pickups, and castle approach.

## Separate gate roles

`scenes/interactables/HouseGate.tscn` uses the imported `assets/bab.fbx` for house environments. `LockableGateBase` supplies its configurable key lock, prompt, two-leaf motion, and collision setup. HouseGate has no chapter exit trigger and cannot transition to Chapter 2. `CastleGate.tscn` remains only as a deprecated compatibility alias to HouseGate.

The Blackwood entrance uses the extracted Driveway Gate Old model `assets/gate_fbx/gate_fbx.fbx` and texture maps under `assets/gate_textures/textures/`. `CastleEntranceGate.tscn` reuses the shared lockable gate behavior and has an entrance-only Chapter 2 trigger. The package permits commercial use with credit but does not identify its creator or source URL; record attribution before release.

## Startup presentation and save flow (2026-12-09)

`project.godot` launches `scenes/ui/SplashScreen.tscn`. Splash transitions to the MainMenu. MainMenu calls `GameManager.start_new_game()` only after save overwrite confirmation, then requests a threaded IntroCinematic load. Continue first validates and applies a v1/v2 save, then threaded-loads its saved existing chapter scene. Chapter select reads saved unlocks without mutating the session and disables missing/unlocked content. Chapter I and II are the only chapter scenes present. Settings persist through `SettingsManager`; credits remain a static accurate attribution panel.

`SceneManager.change_to_threaded(path)` requests ResourceLoader threaded loading, switches to the lightweight LoadingScreen, and the loader displays the engine-reported progress. Existing `change_to(path)` remains for gate/legacy flows.

`resources/cinematics/intro_timeline.json` supplies narration key, subtitle text, stage ID and post-line hold. AudioManager maps each cue key to its actual MP3 path; newly imported `intro_4.mp3` is distinct from `intro_3.mp3`, imports at 8.046 seconds, and plays for the parcel beat with the user-provided four-line caption. `IntroCinematic` owns its camera, AnimationPlayer, Voice-bus player, subtitle, pause/skip controls and temporary staged asset instances. It does not instantiate Chapter 1 until title cards finish or the user skips. Both routes call the same completion path, reset only new-game progress, set a one-shot wake flag, then enter the original Chapter 1 scene. Chapter 1 preserves inventory/session state and consumes that flag for the first-person wake fade.

### Startup implementation and validation note (2026-12-09)

`F5 â†’ SplashScreen â†’ MainMenu`; Start uses the threaded loader to open `IntroCinematic`; completion/skip enters the existing Chapter 1 scene and sets the wake intro flag. Continue validates a supported save and loads the saved chapter checkpoint without replaying the cinematic. Direct project launch, chapter runtime regression, player/gate regressions and full intro-to-Chapter-1 headless progression were exercised. Menu rendering was captured in D3D12; GUI button operation and persistence writes were not automated in the restricted host.

The intro is a staged runtime scene using existing castle, static bride, table/chair set, key and car. It is not a finished cinematic art set: the scene has no Hariom model, parcel or recorder asset, no scream/crash-specific supplied sound, and no full forest road for the drive. The official subtitle strings are configured in the timeline but have not been acoustically synchronized to the MP3s. See `MISSING_ASSETS.md` and `DEVELOPMENT_PROGRESS.md` for acceptance limitations.

`SaveManager` version 2 stores chapter checkpoint scene, inventory, ending, unlocked chapter IDs, player health/stamina and settings. Version 1 saves remain readable. Checkpoints are chapter-start checkpoints; player world position and objective text are derived/not saved. Chapter 1 item pickup saves inventory; the castle exit unlocks/saves Chapter II before its existing transition. SaveManager depends on GameManager and SettingsManager; no new autoload manager is added.

AudioManager registers intro_1..intro_6 and ending_theme. `play_music` uses the Music bus; ending_theme is not called in startup. Narration uses explicit non-loop Voice players. Menu ambience fades out on scene exit. The user replaced `intro_4.mp3` with a distinct file; its user-provided parcel caption is in the timeline. Captions still require acoustic verification.

SettingsManager additionally persists display FPS cap, 3D render scale, mouse/touch sensitivity, invert look, subtitle visibility/size and reduced shake. Brightness and resolution are omitted because the current project has multiple environment resources and no consistent global brightness application.

### Android controls and export

`MobileTouchControls` tracks joystick movement, right-side camera look and action buttons by independent touch ID. Its layout-edit mode lets players drag each icon; normalized positions persist in `SettingsManager.touch_layout_positions` and scale to different screen sizes. The editor is available from the in-game pause menu and dragging controls does not trigger gameplay actions. Windows can preview the HUD through the development setting.

`export_presets.cfg` defines the ARM64 Android test build and its curated resource list for startup, the intro and Chapters 1â€œ2, including runtime-loaded scripts and assets. Android uses `assets/mobile/Hohenzollern_Castle_mobile_lod.glb`; desktop keeps using the original `.blend`. The generated mobile LOD is 55,275 triangles with a 2K texture. Original source assets remain unchanged. The sideload APK is debug-signed and is not a store release.

Android orientation uses Godot's sensor-landscape mode, which supports either landscape rotation. The export package app category is set to Game. The boot flow remains Splash â†’ Main Menu â†’ Start â†’ Intro â†’ Chapter 1; the intro uses the same viewport and subtitle scaling on the landscape phone layout.

## Chapter 1 horror event architecture (2026-12-09)

`HorrorDirector` is the sixth autoload, registered after the existing Game, Scene, Audio, Save and Settings managers. It receives references to the live Chapter 1 player, road/terrain callables, next-objective position and 58 computed horror anchors. The direction is one-way: the Chapter 1 level configures the director, while the director uses the existing managers for inventory flags, audio, settings and save writes. Five saved moving route beats hand off to the existing animated stalker. It does not replace level construction, objective logic, player interaction, the shared gate system or SceneManager.

Spatial zones are lightweight `Area3D` triggers that call the director on player entry; the single route monitor samples at 0.65-second intervals for objective drift, road distance, backtracking and return from the existing world boundary. Weighted cue data lives in the director's event pools and is materialized as `ForestHorrorEvent` resources for signals/debugging. One `ForestFearController` updates hidden fear and heartbeat state. `JumpscareController` supplies a brief center-safe visual accent, while 3D figures use the pooled imported monster instance after view, line-of-sight and capsule-clearance checks. Figure rendering is unshaded, shadowless and short-lived for Mobile. Maximum concurrent figures: one; active positional SFX: six.

Persistent story flags live in `GameManager.horror_flags` and SaveManager version 3. Version 1 and 2 saves remain supported; a new game clears the flags. The castle-key cue listens to GameManager's `item_added` signal. Castle entrance cues connect to the existing gate's `unlocked`/`gate_opened` signals; HouseGate is not connected. Existing pause, Android application pause/resume, reduced-flashing and volume settings govern the new effects. Developer-only cue controls are gated by both the Godot editor feature and a saved debug preference.

See [FOREST_HORROR_EVENT_MAP.md](FOREST_HORROR_EVENT_MAP.md) for the sampled world coordinates, cue library, thresholds, asset findings and validation limits.

## Android performance and touch layout follow-up (2026-12-09)

On a fresh mobile install, SettingsManager starts at Low graphics, 30 FPS and 0.72 render scale; values in an existing `user://settings.json` still take precedence. Chapter 1 applies platform-specific vegetation/rain distances and disables moon shadow maps only for Android Low. The render-scale preference is applied immediately during gameplay. The pause menu's scrollable Touch Control Settings includes a prominent **MOVE BUTTONS ON SCREEN** action. It resumes gameplay in edit mode; `MobileTouchControls` keeps its independent touch IDs while a control is dragged and commits its normalized safe-area position on release. Its top **DONE** action exits edit mode. `project.godot` uses a dark fallback clear color to reduce white frames before a scene's first render; the user's device-specific white-frame issue was not reproducible on the desktop host.

## Phase 07 active enemy architecture (2026-12-09)

Chapter 1 owns one `ForestStalker` instance and the terrain navigation resource it needs. The enemy uses a CharacterBody3D capsule, NavigationAgent3D over 784 manually connected terrain cells, physics-ray local steering, and one imported Zombie Idle rig. Ten validated FBX clips are compiled into `resources/enemies/zombie_animation_library.tres`; the animation scenes' duplicate meshes are never loaded at runtime. The runtime dependency graph is `chapter_01_level â†’ ForestStalker â†’ player + managers`; there is no new singleton and no AI-to-level cyclic reference.

Player controller emits rate-limited footstep noise and exposes existing sprint/crouch/flashlight state. ForestStalker consumes those and camera/line-of-sight checks, uses the shared HorrorDirector fear/heartbeat hook and AudioManager positional SFX, and applies damage through `FirstPersonPlayer.take_damage`. The medical kit remains on its existing inventory path. Lethal damage displays a retry button; the stalker retreats on death and on the castle gate's existing `gate_opened` signal. Crouching is the hiding mechanic: visual detection drops to 6.5 m and a chase breaks into search after 1.35 s of crouched, out-of-sight separation. Its hit timing and state transitions are covered by `tests/phase07_enemy_integration_test.tscn`, the Chapter 1 runtime test and `tests/module1_monster_behavior_test.tscn`.

No active enemy AI is attached to `HouseGate`; the entrance trigger, Chapter 2 transition and objective progression remain unchanged. HorrorDirector's ambient apparitions now instance the same animated Mixamo rig and clip library as the stalker, with `monster+insects.fbx` retained only as a no-rig fallback. Neither the stalker nor the apparitions identify the figure as Hariom.

The public export presets (Android and Windows) exclude `audio/emergency_audio.mp3` because its rights are unverified. `CrashRadio` keeps the development recording local and falls back to radio static plus the synchronized quarantine subtitle when the stream is unavailable, so the story beat and stalker lockout survive in distribution builds. The ending song remains unused in Chapter 1.

## Phase 07 horror audio extension (2026-12-09)

The existing AudioManager registry is the only source of audio streams. HorrorDirector dispatches bounded positional one-shots on the current SFX bus; there are global and horror-specific caps, inverse-distance attenuation, non-repeating jumpscare variants, a short stinger cooldown, and an ambience-only transient amplifier effect. The temporary duck does not write SettingsManager values. Owner-attached AudioStreamPlayer3D loops for the ForestStalker follow movement and proximity and are stopped on owner/chapter teardown. Pause/lifecycle flows also pause active AudioPlayers.

Primary and secondary attack cues align to their existing validated animation hit fractions, while damage and the optional `successful_hit_audio_key` remain behind the confirmed range/LOS hit check. Audio assets are not edited. Exact animation-event footfall sync and an appropriate successful-hit body impact require additional authored material.

### Chapter 1 radio and high-intensity horror follow-up (2026-12-09)

`CrashRadio.tscn` is mounted as a child of the existing wreck car. Once player control returns, the unique `crash_radio_quarantine_warning` story flag allows one automatic broadcast after a short delay or approach. `AudioManager` owns a runtime Radio bus with high/low-pass shaping routed through SFX; the original emergency MP3 and existing FM static are played positionally at the dashboard. The player subtitle follows the full imported stream length, and HorrorDirector blocks interrupting events and ducks/restores ambience. Checkpoint save preserves the one-time flag. There is no separate broken-radio recording or separable headlight-light node in the imported car.

The HorrorDirector still owns spatial anchors, wrong-turn/backtracking rules, fear and optional cues. Five saved route beats call the existing single `ForestStalker` actor for actual crossing/ambush/chase behavior. The stalker uses NavigationAgent3D, the shared animation library and existing attack logic. Extreme maps to persisted `high`; fresh installs and explicit Reset Settings use it, while existing saved preferences remain authoritative. Full 15-minute pacing, three complete route logs, Android performance and phone visuals remain unverified; do not infer them from headless tests.
