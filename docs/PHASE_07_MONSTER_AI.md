# Phase 07 — Chapter 1 active forest stalker

## Animation asset audit

The ten user-added FBXs under `res://assets/animations/` all import through Godot 4.7.2. Each contains one mesh, one material/texture, a 72-bone `Skeleton3D`, and one 53-track animation named `mixamo_com`. Every clip uses the same ordered Mixamo bone names and matching animation track paths, so no retargeting is necessary.

| Source file | Reused as | Clip duration |
|---|---|---:|
| `Left Turn.fbx` | `turn_left` | 0.93 s |
| `Right Turn.fbx` | `turn_right` | 0.93 s |
| `Zombie Attack.fbx` | `attack_primary` | 4.63 s |
| `Zombie Attack (1).fbx` | `attack_secondary` | 2.63 s |
| `Zombie Crawl.fbx` | `crawl` | 5.13 s |
| `Zombie Death.fbx` | `death` | 2.97 s |
| `Zombie Idle.fbx` | `idle` | 6.10 s |
| `Zombie Reaction Hit.fbx` | `hit_reaction` | 2.00 s |
| `Zombie Run.fbx` | `run` | 0.80 s |
| `Zombie Walk.fbx` | `walk` | 4.03 s |

The rig has 14,934 triangles. `tools/build_zombie_animation_library.gd` validates the shared bone and track signatures and writes the ten animation resources to `res://resources/enemies/zombie_animation_library.tres` (about 1.8 MB). Runtime uses that compiled resource and instances only `Zombie Idle.fbx` as the character model; the other nine FBX scenes and their duplicate textures are not loaded into a running game. The Godot `AnimationTree` state machine binds all ten clips to that rig.

## Runtime behavior

`res://scenes/enemies/ForestStalker.tscn` is spawned once by the existing Chapter 1 level after its terrain/forest build. Its `NavigationAgent3D` follows a manually generated 28 × 28 coarse navigation surface whose 784 cells sample the level's actual terrain function. The surface is made once per Chapter 1 load; ordinary world collision and short physics rays handle local obstacles. The enemy sleeps outside 68 m and remains hidden until the player has the flashlight and enters its active radius, then waits 10 seconds before appearing. It also commits to a real chase periodically (`_hunt_timer`, 42-68 s standard, scaled by intensity) instead of only trailing the player.

The finite state flow is dormant, patrol/stalk, alert, chase, search, attack, flashlight stun, retreat, and dead. Awareness uses line of sight, player view direction, movement/crouch/sprint noise, and flashlight aim. The two attacks use distinct animation durations and hit fractions: the first hit is at 43% of its 4.63 s clip (about 1.99 s); the second is at 57% of its 2.63 s clip (about 1.50 s). A hit still requires range and a clear ray. The enemy makes one positional `monster_growl` call through the existing AudioManager at chase start, contributes fear through HorrorDirector, disengages after a chase/attack, on death, and when the castle gate opens. It does not reveal Hariom.

Player footsteps now emit a small intensity signal for hearing; movement, inventory and the existing medical kit remain on their original paths. Lethal damage brings up a touch-capable retry panel and disables player input. Low horror intensity narrows the stalker's hearing/vision and lowers its damage. The system adds no monster lights, particles, per-tree callbacks, or new autoload.

### Hiding and escape

Crouching is a real hiding mechanic, not only a slower walk. Visual detection drops from 15 m to 6.5 m while crouched (23 m sprinting), before the Low/Standard/Extreme aggression multiplier. During a chase, if the player crouches, breaks line of sight and stays more than 5 m away for 1.35 s, the stalker loses the lock, routes to the last seen position and enters its search state. Breaking cover without crouching still leaves the player pursued until the 12 s chase timeout. Flashlight aim can still stun the stalker, and opening the castle gate sends it into retreat, so there are three supported escapes: hide, blind and cross the threshold.

## Validation

- `tests/phase07_animation_audit.tscn`: all ten FBXs loaded; shared rig/track checks passed.
- `tests/phase07_enemy_integration_test.tscn`: both animation-synchronized attacks, no early damage, one hit per attack, medical kit, player death/retry UI, and enemy retreat passed.
- `tests/chapter_01_runtime_validation.tscn`: Chapter 1 world, objective order, items, gate, tree collisions, grass and barriers passed; confirms the hidden stalker, 784-polygon navigation region, and a traversable patrol path.
- Existing player, mobile multitouch, castle entrance and house gate test scenes passed.
- `tests/module1_monster_behavior_test.tscn` (Module 1) proves the ambient forest watcher now instances the animated Mixamo rig, loads the ten-clip library, plays `phase07/walk`/`phase07/run`, visibly moves and leaves on time. It also proves the live Chapter 1 stalker navigates, drives a locomotion clip through the AnimationTree, advances its skeleton pose and lands a real attack (100 → 82 health), and that crouch-cover cuts detection to 6.5 m and breaks a chase into search.
- `tests/module1_distribution_test.tscn` verifies the public export boundary, the development radio recording, the ending-song separation and the authored content budget (51 cues, 19 visual beats, 58 anchors in the chapter runtime).
- Four 1280 × 720 rendered Windows Forward Mobile captures were saved in `res://tests/phase07_screenshots/` and inspected. The idle, walk, run, and secondary-attack poses are distinguishable, and the Mixamo +Z forward-axis correction now faces the character toward the player.
- Exported `builds/android/TheLastVow_Phase07_MonsterTest.apk` (407,115,121 bytes); v2/v3 signature verification passed. Manifest inspection found the expected package, THE LAST VOW app label, Game category and user-landscape orientation. `adb devices -l` reported no connected devices.
- Android device play and performance are still follow-up checks; a desktop frame capture does not prove phone performance.

## Remaining limitations

This phase adds one active enemy instance and its scripted AI; it does not add a weapon, monster health feedback UI or a second active monster. Hiding is crouch plus broken line of sight, not a network of authored closets or tactical cover points. Navigation is a coarse terrain grid with collision steering rather than an obstacle-carved bake. Creature-specific attack audio and a verified license/credit for the user-added animation pack are not documented in the project. The existing certificate-store warning is from this Windows host, not the game.

### Module 1 ambient-watcher fix

The reported "monster appears but does nothing" was caused by `HorrorDirector._spawn_apparition` reusing `assets/monster+insects.fbx`, which imports one skeleton and 120,666 triangles but **zero animation clips**. Every ambient watcher, crossing or lightning reveal was therefore a frozen statue. Ambient figures now instance the same animated Mixamo rig and `zombie_animation_library.tres` as the active stalker, choose `walk`/`run`/`crawl`, and visibly cross or close distance before disappearing. The near-black silhouette material, short visibility range, shadow disabling and mobile render limits are preserved. The static FBX remains an emergency visual fallback only when the rig cannot be loaded; it is no longer the normal apparition path.

## Phase 07 audio timing addendum

Monster walk/run audio is an actor-attached positional loop driven by AI locomotion state and speed. Source animation clips contain no authored footstep method/event tracks. Attack sounds are emitted at the validated contact fractions already used for damage: primary 43% (about 1.99 s) and secondary 57% (about 1.50 s). Damage, `attack_hit`, and the optional hit-only audio key are guarded by the successful range/line-of-sight check. A footfall marker pass is still needed for exact left/right contact sync; no source animation asset was modified.
