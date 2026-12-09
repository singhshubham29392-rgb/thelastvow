# Phase 07.4 - Connected forest expansion

Status: implementation and validation in progress; duration acceptance pending.

## Layout

The original 250 m forest, start props and original road mesh remain. The south
boundary opens into fifteen 100 m forest chunks from Z=-125 to Z=-1625. The existing
CastleEntranceGate scene moves to Z=-1620; its audio and transition script remain.
The first ten-chunk prototype measured 2,314.00 m. Concurrent work extended it to
fifteen chunks; the reconciled version requires a fresh geometry measurement.
Neither measurement is a completed-playthrough duration.

| Area | Location | Gameplay |
| --- | --- | --- |
| The Accident | Original wreck, Z=96 | Flashlight, medical kit, radio |
| Whispering Woods | Original winding forest | Existing positional cues and moving stalker |
| Abandoned Cabin | Z=-235 | Enter the survey hut and read the keeper's map |
| Quarantine Zone | Z=-430 to -456 | Read evacuation log; visible rubble forces a shoulder detour |
| Lost Key | Z=-990 to -1085 | Keeper's note, survey marker, original castle-key pickup |
| Deep Forest | Z=-1280 onwards | Animated appearances, pursuits, boulder cover |
| Run to Blackwood | Z=-1530 to -1620 | Final pursuit opportunity and original gate |

No character identity is revealed by the clues. Clues use the existing USE ray and
Android interaction action, can be reread, and save flags through SaveManager.
Reading a clue records a restart checkpoint on the nearby road. Older saves with
no new checkpoint field retain their inventory and start at the original wreck.

## Geometry and activation

- Original terrain and vegetation are retained.
- Extension uses shared imported tree meshes in chunk-local MultiMeshes, sampled
  height-map collisions, a winding mud trail and reused boulder scenes.
- Visible terrain banks guide traversal; the extension adds no invisible walls.
- Fifteen extension visuals activate by Z distance: 115 m Low/Medium, 160 m High.
- Terrain and navigation remain resident; distant visuals/processes deactivate.
  Ground collision remains resident, so activation cannot remove ground under the
  player. Distant tree collision groups deactivate with their corresponding chunks.
- Navigation strips follow the road. A bidirectional link joins the original grid.
- Cabin uses the existing gate masonry material and simple collidable geometry.
- One active stalker is reused; only a distant dormant actor can be repositioned
  behind the camera for a later encounter. The original animation library remains.

## Encounters and measurement

Forty spatial extension opportunities are authored, including twenty moving
apparitions and five chase requests. Opportunities are retried if spawning fails;
registration does not count as an experienced event. Original encounters remain.
Consequently, the combined 38-50 event budget still needs measured tuning.

`expanded_journey.gd` records gameplay time while player physics is enabled,
excluding pause/death/loading. Visual entries require successful visible apparition
spawns; extension audio entries require successful playback; chases and attacks use
the real stalker's signals. Health changes are recorded separately. The transition
signal marks completion. These measurements do not establish subjective scare
quality, and movement appearances are not automatically accepted as jumpscares.

`tests/expanded_playthrough.tscn` drives the actual player controller and collision.
It reports incomplete routes on death/stall rather than estimating missing time.
This is automated traversal, not human first-time playtesting.

## Audio and platform boundaries

No replacement authorized ElevenLabs recording was found in the project audio
tree. The existing recording remains a development asset; export exclusion is
restored for both presets and the existing static/subtitle fallback remains.
The missing authorized voice is an outstanding asset requirement.

Android device frame time, thermals, touch feel and physical orientation handling
require device testing. Headless CPU/process samples are not GPU or phone results.
Original build files are preserved; expanded builds use distinct filenames.

## Recorded traversal failures

The first normal automated run stopped at a cabin collision after 174.65 gameplay
seconds. It recorded 3 visible appearances, 2 extension audio events and 1 chase,
with no health loss. It did not complete Chapter 1 and is not a duration acceptance
result. The cabin was moved to the outside of a road bend, and the route driver now
enters and exits through the doorway before rejoining the trail.
