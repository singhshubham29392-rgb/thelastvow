# Development progress

## Phase 01.1 status: COMPLETE

The existing Godot project was retained. Godot 4.7.2, the Mobile renderer, Jolt physics, the five autoload managers, the original THE LAST VOW logo, and existing UI assets are preserved.

- The visual showcase remains available at `res://scenes/environment/AssetShowcase.tscn` through `res://scenes/foundation_test.tscn`; the showcase was not rebuilt during final validation.
- Reusable repaired scenes cover one textured car, a normalized tree, all 70 individual rock variants, grass, grass patches, real bush, barren soil, mud, and gravel road. Source model files were not deleted or overwritten.
- Final Phase 01.1 validation: `tests/phase_01_1_asset_validation.gd` loaded all 8 environment wrappers and all 70 rock scenes. It reported `PHASE_01_1_ASSET_LOAD_PASS`.
- A graphical D3D12 capture of the visual showcase was rendered and inspected earlier in this phase. Godot's headless dummy renderer reports three `material is null` errors while processing the cutout foliage wrappers, but each wrapper loads and the foliage is visible in the D3D12 capture. No script parse or missing-resource errors remain in the final editor scan.
- The prior `MonkeyTeeth.blend` lowercase texture URI warning remains documented in `ASSET_AUDIT.md`. That asset is not required for Chapter 1, is not referenced by PlayerTest, and does not block Phase 01.1. The Blender source and texture remain untouched.
- The engine also prints host certificate-store and restricted `user://` log/settings-write errors in this environment; these are not project resource failures.

### Gate role correction

- `res://assets/bab.fbx` is the house gate. It is now organized as `res://scenes/interactables/HouseGate.tscn`. It retains its imported model, materials, collision, and smooth two-leaf motion; locking/key settings remain configurable. It has no chapter exit area, chapter transition behavior, or borrowed castle entrance sound.
- The existing `CastleGate.tscn` path and `castle_gate_runtime_test.tscn` test entry are retained as compatibility files. The scene is explicitly a deprecated alias to HouseGate; its test now verifies the house gate never advances chapters. New code must use `HouseGate.tscn` for that model.
- The castle opening MP3 is registered as `castle_gate_open` and reserved for the separate Blackwood Castle entrance. It is imported as `AudioStreamMP3`; its actual spatial playback state and SFX route were validated before this gate-role correction. It is not assigned to HouseGate.

## Phase 02 status: IN PROGRESS

- `res://scenes/player/PlayerTest.tscn` remains a focused technical test scene; F5 now launches the playable Chapter 1 level.
- Added a shared `res://scenes/player/Player.tscn` with first-person mouse look, WASD movement, sprint, crouch, jump, center-ray interaction, flashlight spot light, logo/HUD, and Android touch action buttons plus screen-drag look support.
- Added flashlight and castle-key pickups. PlayerTest starts a clean Chapter 1 session, grants and toggles the flashlight through interaction, updates key/flashlight HUD state, and includes a sparse road/tree/rock test area using the repaired assets.
- Chapter 2 now uses the same player scene and has ground collision. `PlayerTest` loads `CastleEntranceGate.tscn` only when that specific scene exists; it never substitutes the house gate.
- `tests/player_system_runtime_test.tscn` passed PlayerTest loading, center-ray pickup interaction, flashlight pickup/toggle, key inventory, forward movement, and no-house-gate-substitution checks.
- The separate Blackwood gate is imported from `res://assets/gate_fbx/gate_fbx.fbx`; the extracted maps are under `res://assets/gate_textures/textures/`. `CastleEntranceGate.tscn` uses that FBX, with two leaf pivots, leaf and pillar collision, positional SFX, key lock, and an entrance-only Chapter 2 trigger. The gate integration test passes. Source creator/license attribution is still incomplete.
- `tests/house_gate_runtime_test.tscn` passes configurable key lock, two-leaf animation, and no chapter transition. The legacy castle test entry remains a compatibility alias for HouseGate.

## Current validation limits and next step

Android touch controls still need device testing. The full six-chapter build and monster combat system have not started.

### Final handoff validation note (2026-12-08)

Godot 4.7.2 is installed at the path listed in the Phase 03 request. F5 now launches `res://scenes/chapters/chapter_01/chapter_01.tscn`; `PlayerTest.tscn` remains available for technical checks. The extracted entrance FBX is integrated and its headless integration test passes. This environment reports unrelated `user://logs` and root-certificate-store errors. Android hardware testing has not been performed.

## Chapter 1 gameplay stabilization — Phase 1

- Corrected the goal sequence so distance to the gate cannot bypass the flashlight, medical kit, or key objectives.
- Moved the flashlight to the wreck roof and placed the key beside the wreck. No medical kit source model exists in the asset tree, so `MedicalKitPickup.tscn` provides a small Godot-native pickup using the existing generic ray interaction.
- Added two roadside boulder rows with collision to reduce shoulder bypasses. The castle gate's existing key requirement and leaf/pillar collision remain in place.
- Corrected the entrance FBX leaf offsets under the hinge pivots; the gate now visibly closes across the road before it animates open.
- Interaction prompts now show `[E / USE]`, matching desktop input and the Android touch action label. Inventory detail lists all three required items.
- `tests/chapter_01_runtime_validation.tscn` validates F5 scene choice, player grounding, terrain collision, pickups and objective order, the locked gate, side barrier collision, and instanced foliage. It passed with Godot 4.7.2. Castle gate, HouseGate, PlayerTest, and Phase 01.1 smoke tests also passed in the final validation run.
- Visual road/material/HUD polish and rain/fog density remain outside this gameplay-only pass; review them in the next phase after this build is tested.
