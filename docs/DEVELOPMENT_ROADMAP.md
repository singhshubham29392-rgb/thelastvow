# Development roadmap

1. Complete Phase 01 foundation and asset import review.
2. Implement first-person player controller, interaction ray, flashlight, crouch/sprint, and mobile touch controls. **In progress:** PlayerTest boots and movement/pickup/flashlight tests pass; castle entrance integration awaits the specified Driveway Gate Old FBX.
3. Build one short greybox chapter and validate pacing, navigation, and performance on Windows and Android.
4. Establish enemy perception/chase/attack states and horror audio/lighting systems.
5. Expand chapter template through six chapters; author narrative objectives and transitions.
6. Implement inventory, clues, save checkpoints, and ending-flag tracking.
7. Build three ending sequences and narrative state checks.
8. Optimize and profile target devices; configure platform exports and accessibility settings.

Do not produce all chapters before the player loop and one representative chapter are validated.

## Active milestone

F5 launches `scenes/chapters/chapter_01/chapter_01.tscn`; `scenes/player/PlayerTest.tscn` remains a focused test scene. Chapter 1 has the extracted Blackwood entrance at `res://assets/gate_fbx/gate_fbx.fbx`, and the key-to-gate-to-Chapter-2 integration test passes. The remaining roadmap should focus on gameplay and visual playtesting rather than waiting for the gate model.
