# Missing assets and dependencies

The original project asset tree remains intact. Unity `Library/` cache data remains excluded from export and has not been deleted.

## Chapter 1 assets

- There is no dedicated flashlight prop model. `scenes/interactables/FlashlightPickup.tscn` uses a small Godot-native visual and grants the camera-mounted light.
- There is no medical kit model. `scenes/interactables/MedicalKitPickup.tscn` uses a small Godot-native kit visual and the existing collectible interaction.
- No suitable abandoned house model has been selected. The castle key is placed by the crash wreck until a house environment asset is chosen.
- The house gate `res://assets/bab.fbx` is present and separate from the castle entrance.

## Blackwood castle gate source

- The extracted model is present at `res://assets/gate_fbx/gate_fbx.fbx` (the archive is not required at runtime). Its extracted diffuse and normal maps are in `res://assets/gate_textures/textures/`.
- The gate scene uses that model: `res://scenes/interactables/CastleEntranceGate.tscn`. Its integration test passes for locked state, key requirement, collision, two-leaf animation, SFX, and Chapter 2 crossing.
- `Gate Details.txt` allows commercial use with credits but provides no creator name, source URL, or exact attribution. Obtain and record those before release.
- The gate opening MP3 is `res://audio/soundreality-large-metal-gate-door-knocking-544742.mp3` and is registered as `castle_gate_open` on the existing SFX bus.

## Other import dependencies

- Blender and texture dependencies may vary for `.blend`, FBX, OBJ, and GLTF assets; validate each source before chapter use.
- Unity scenes, prefabs, shaders, animator controllers, and Unreal `.uasset`/`.umap` files are not directly usable Godot resources. Export interoperable source files and recreate engine-specific behavior in Godot.
- Source attribution for the castle gate remains the only known licensing information gap for the currently integrated Chapter 1 assets.

## Known non-blocking import warning

`MonkeyTeeth.blend` contains an embedded URI for `res://assets/textures/texture_diffuse.png`, while the preserved file is `res://assets/Textures/texture_diffuse.png`. Godot warns about this casing mismatch on editor scans. The asset is not needed for Chapter 1; its original source remains untouched.
