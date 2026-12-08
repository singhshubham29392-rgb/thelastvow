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

`scenes/player/Player.tscn` is the shared `CharacterBody3D` controller. It reads the existing InputMap for movement, sprint, crouch, jump, interact, and flashlight. A center ray targets layer 2 interactables. Android receives touch action buttons and upper-screen drag look while Windows uses captured mouse look. The flashlight is acquired as an inventory item and toggles its `SpotLight3D`; the HUD uses the existing THE LAST VOW logo asset.

`scenes/player/PlayerTest.tscn` starts a clean technical session with the player, pickups, repaired environment samples, and the castle entrance. The playable Chapter 1 scene is `scenes/chapters/chapter_01/chapter_01.tscn`; it builds the forest route, wreck, required item pickups, and castle approach.

## Separate gate roles

`scenes/interactables/HouseGate.tscn` uses the imported `assets/bab.fbx` for house environments. `LockableGateBase` supplies its configurable key lock, prompt, two-leaf motion, and collision setup. HouseGate has no chapter exit trigger and cannot transition to Chapter 2. `CastleGate.tscn` remains only as a deprecated compatibility alias to HouseGate.

The Blackwood entrance uses the extracted Driveway Gate Old model `assets/gate_fbx/gate_fbx.fbx` and texture maps under `assets/gate_textures/textures/`. `CastleEntranceGate.tscn` reuses the shared lockable gate behavior and has an entrance-only Chapter 2 trigger. The package permits commercial use with credit but does not identify its creator or source URL; record attribution before release.
