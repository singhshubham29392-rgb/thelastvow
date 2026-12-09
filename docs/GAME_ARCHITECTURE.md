# Game architecture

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

`F5 → SplashScreen → MainMenu`; Start uses the threaded loader to open `IntroCinematic`; completion/skip enters the existing Chapter 1 scene and sets the wake intro flag. Continue validates a supported save and loads the saved chapter checkpoint without replaying the cinematic. Direct project launch, chapter runtime regression, player/gate regressions and full intro-to-Chapter-1 headless progression were exercised. Menu rendering was captured in D3D12; GUI button operation and persistence writes were not automated in the restricted host.

The intro is a staged runtime scene using existing castle, static bride, table/chair set, key and car. It is not a finished cinematic art set: the scene has no Hariom model, parcel or recorder asset, no scream/crash-specific supplied sound, and no full forest road for the drive. The official subtitle strings are configured in the timeline but have not been acoustically synchronized to the MP3s. See `MISSING_ASSETS.md` and `DEVELOPMENT_PROGRESS.md` for acceptance limitations.

`SaveManager` version 2 stores chapter checkpoint scene, inventory, ending, unlocked chapter IDs, player health/stamina and settings. Version 1 saves remain readable. Checkpoints are chapter-start checkpoints; player world position and objective text are derived/not saved. Chapter 1 item pickup saves inventory; the castle exit unlocks/saves Chapter II before its existing transition. SaveManager depends on GameManager and SettingsManager; no new autoload manager is added.

AudioManager registers intro_1..intro_6 and ending_theme. `play_music` uses the Music bus; ending_theme is not called in startup. Narration uses explicit non-loop Voice players. Menu ambience fades out on scene exit. The user replaced `intro_4.mp3` with a distinct file; its user-provided parcel caption is in the timeline. Captions still require acoustic verification.

SettingsManager additionally persists display FPS cap, 3D render scale, mouse/touch sensitivity, invert look, subtitle visibility/size and reduced shake. Brightness and resolution are omitted because the current project has multiple environment resources and no consistent global brightness application.

### Android controls and export

`MobileTouchControls` tracks joystick movement, right-side camera look and action buttons by independent touch ID. Its layout-edit mode lets players drag each icon; normalized positions persist in `SettingsManager.touch_layout_positions` and scale to different screen sizes. The editor is available from the in-game pause menu and dragging controls does not trigger gameplay actions. Windows can preview the HUD through the development setting.

`export_presets.cfg` defines the ARM64 Android test build and its curated resource list for startup, the intro and Chapters 1–2, including runtime-loaded scripts and assets. Android uses `assets/mobile/Hohenzollern_Castle_mobile_lod.glb`; desktop keeps using the original `.blend`. The generated mobile LOD is 55,275 triangles with a 2K texture. Original source assets remain unchanged. The sideload APK is debug-signed and is not a store release.

Android orientation uses Godot's sensor-landscape mode, which supports either landscape rotation. The export package app category is set to Game. The boot flow remains Splash → Main Menu → Start → Intro → Chapter 1; the intro uses the same viewport and subtitle scaling on the landscape phone layout.
