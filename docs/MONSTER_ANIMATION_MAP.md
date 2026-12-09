# Chapter 1 Monster Animation Map

Updated 2026-12-09. Source clips and original source files are preserved.

## Runtime rig

- Character scene: `res://scenes/enemies/ForestStalker.tscn`.
- Rig source: `res://assets/animations/Zombie Idle.fbx` (14,934 triangles; one mesh/material/texture).
- Compiled clips: `res://resources/enemies/zombie_animation_library.tres`.
- Builder/audit: `res://tools/build_zombie_animation_library.gd`.
- Skeleton compatibility verified across ten FBX clips (72 bones; 53 animation tracks).

| Runtime alias | Imported source clip | Use |
|---|---|---|
| `idle` | Zombie Idle | Dormant/standing and recovery |
| `walk` | Zombie Walking | Patrol and stalk locomotion |
| `run` | Zombie Running | Chase, escape pressure and scripted road crossing |
| `crawl` | Zombie Crawl | Low-profile search |
| `attack_primary` | Zombie Attack | First attack, hit check at the configured 43% animation fraction |
| `attack_secondary` | Zombie Attack (1) | Alternate attack, hit check at the configured 57% fraction |
| `hit_reaction` | Zombie Hit Reaction | Confirmed damage reaction |
| `death` | Zombie Death | Lethal state |
| `turn_left` | Zombie Turn Left | Alert turn |
| `turn_right` | Zombie Turn Right | Alert turn |

The attack timings are animation-relative hit windows, not authored footfall/contact markers. Misses do not damage or play the optional confirmed-hit impact. The supplied attack clips contain no synchronized audio markers.

## Horror appearances

`HorrorDirector` uses the same compatible rig for brief watcher appearances and delegates moving crossings/ambushes/chases to the active `ForestStalker`. No full enemy duplication is loaded. The separately imported `res://assets/monster+insects.fbx` has 55 mesh nodes, one skeleton, 120,666 triangles and no imported animations; it is a fallback silhouette asset only and must not be used as a moving monster.

## Validation limits

Headless enemy integration verified both distinct attack clips and their damage windows. Module behavior runtime evidence verifies navigation movement and changing skeleton pose for the watcher/stalker, plus the scripted-crossing handoff to the existing actor (20/20 checks). Dense-tree path quality, three complete player routes, Android animation cost, motion capture quality and source-pack distribution rights require manual follow-up.
