# Phase 07 â€” Horror Audio Map

Updated 2026-12-09. All audio remains under the existing `AudioManager`; no duplicate manager or bus was introduced.

## Phase 07.4 carry-forward

The extension reuses AudioManager and HorrorDirector's existing cue/audio pool; no additional audio files were added. The emergency voice remains excluded from curated Android/Windows exports until redistribution rights are confirmed. Headless integration confirms the development broadcast still resolves and the static/subtitle fallback contract remains available. Zombie continuity changes do not alter monster audio routing or attack cues.

## Added MP3 files and import validation

Fourteen newly present files were found across two arrivals; all are MP3s. Godot 4.7.2 imported and loaded each as an `AudioStream`; the integration audit reports positive stream durations. The sizes below describe source files on disk. Audio content was not manually listened to in this automated pass.

| Exact resource path | Format | Source bytes | Duration | Source credit and license status |
|---|---|---:|---:|---|
| `res://audio/audiopapkin-monster-footsteps-on-gravel-295850.mp3` | MP3 | 714,240 | 22.32 s | AudioPapkin; Pixabay Content License listing. |
| `res://audio/dffdv-monster-warrior-roar-195877.mp3` | MP3 | 158,976 | 4.97 s | dffdv; Pixabay Content License listing. |
| `res://audio/dragon-studio-breaking-wood-356120.mp3` | MP3 | 259,134 | 8.10 s | DRAGON-STUDIO; Pixabay Content License listing. |
| `res://audio/dragon-studio-car-honk-386166.mp3` | MP3 | 35,108 | 1.10 s | DRAGON-STUDIO; Pixabay Content License listing. |
| `res://audio/freesound_community-044538_female-heavy-breathing-62329.mp3` | MP3 | 565,080 | 17.66 s | Original sound attributed on Pixabay to Freesound community; retain Pixabay listing/credit record. This is explicitly a female human breath recording. |
| `res://audio/freesound_community-breath-stinger1-96164.mp3` | MP3 | 191,520 | 9.58 s | Tissman (Freesound), distributed from Pixabay under its Content License listing. |
| `res://audio/freesound_community-demon-laugh-71145.mp3` | MP3 | 465,120 | 23.26 s | deleted_user_7209547 (Freesound), distributed from Pixabay under its Content License listing. |
| `res://audio/freesound_community-jumpscare_sound-95043.mp3` | MP3 | 64,365 | 1.36 s | 0-0ZaCh (Freesound), distributed from Pixabay under its Content License listing. |
| `res://audio/freesound_community-jumpscare-101350.mp3` | MP3 | 43,467 | 2.01 s | Tommi3426 (Freesound), distributed from Pixabay under its Content License listing. |
| `res://audio/freesound_community-whispers-and-screams-87177.mp3` | MP3 | 123,715 | 3.87 s | Fyodore (Freesound), distributed from Pixabay under its Content License listing. |
| `res://audio/universfield-female-crying-02-291097.mp3` | MP3 | 483,840 | 15.12 s | Universfield; Pixabay Content License listing. |
| `res://audio/universfield-scared-woman-scream-191977.mp3` | MP3 | 50,155 | 1.57 s | Universfield; Pixabay Content License listing. |
| `res://audio/freesound_community-fm-radio-static-82334.mp3` | MP3 | 136,320 | 6.82 s | caculo (Freesound), distributed from Pixabay under its Content License listing. |
| `res://audio/emergency_audio.mp3` | MP3 | 537,714 | 32.55 s | User-identified original quarantine-warning recording; creator/source rights are not in project metadata. Used by the crashed-car radio in the development project only, and explicitly excluded from public/Android/Windows builds. |

The source pages identify the footsteps, roar, wood break, horn, female breathing, breath stinger, demon laugh, two jump cues, whispers/screams, crying, scared-woman scream and radio static under the Pixabay Content License. See [AudioPapkin footsteps](https://pixabay.com/sound-effects/horror-monster-footsteps-on-gravel-295850/), [monster roar](https://pixabay.com/sound-effects/horror-monster-warrior-roar-195877/), [wood break](https://pixabay.com/sound-effects/film-special-effects-breaking-wood-356120/), [car honk](https://pixabay.com/sound-effects/film-special-effects-car-honk-386166/), [female breathing](https://pixabay.com/fr/sound-effects/gens-044538-female-heavy-breathing-62329/), [breath stinger](https://pixabay.com/sound-effects/horror-breath-stinger1-96164/), [demon laugh](https://pixabay.com/sound-effects/horror-demon-laugh-71145/), [jump cue 95043](https://pixabay.com/sound-effects/jumpscare-sound-95043/), [jump cue 101350](https://pixabay.com/sound-effects/film-special-effects-jumpscare-101350/), [whispers and screams](https://pixabay.com/sound-effects/horror-whispers-and-screams-87177/), [female crying](https://pixabay.com/sound-effects/people-female-crying-02-291097/), [scared woman scream](https://pixabay.com/sound-effects/people-scared-woman-scream-191977/), and [FM radio static](https://pixabay.com/sound-effects/film-special-effects-fm-radio-static-82334/). Recheck the source terms before a commercial release and keep creator credits with the project. The source/rights for `emergency_audio.mp3` are unknown.

The curated Android export list includes the 13 Pixabay-listed MP3s. The user's `emergency_audio.mp3` is **not** exported: both Android and Windows presets exclude it because its creator/source rights remain unverified. In the development project the CrashRadio still plays it; in a distribution build where the stream cannot load, `CrashRadio._start_static_only_broadcast()` preserves the story beat with the FM-static bed, the full `RADIO: Quarantine breach. Do not enter Blackwood.` subtitle, the story-broadcast lock and the same aftermath roar. The existing FM radio static clip is reused for lead crackle, end interference and the signal-lost interaction; no separate broken-radio recording was found.

## Routing and event use

| AudioManager key | Use |
|---|---|
| `monster_footsteps` | Actor-attached `AudioStreamPlayer3D` loop while the stalker moves; pitch and level follow locomotion speed/state. Range 36 m. The recording itself contains a footstep sequence and loops only during movement. |
| `monster_roar` | Secondary attack's strike-frame cue and creature pressure. |
| `monster_growl` | Primary attack's strike-frame cue, chase and story pressure. |
| `monster_breathing` | Low, distance-scaled stalker breath loop at 18 m; this source is labeled female human breathing, so its intended creature fit must be confirmed in the audition scene. Replace with a creature-specific recording if it reads as Khushi's voice. |
| `branch_break` | Rare roadside/woodland event, spatially offset from the player. |
| `car_horn` | Rare accident-area event at Khushi's wreck; pulses the existing damaged-tail-light glow without strobing. |
| `breath_stinger` | Rare backtracking breath cue. |
| `demon_laugh` | Very rare deep/hidden forest cue. |
| `jumpscare_stinger` | Two stinger variants, randomly selected without immediate repetition; integrated with the reusable JumpscareController. |
| `whispers_screams`, `distant_crying`, `female_scream` | Low-frequency wrong-turn, deep-forest, dead-end and optional exploration cues. They are not generated character dialogue. |
| `radio_static` | Rare, distant hidden-forest interference cue. |
| `emergency_audio` | Automatic one-time dashboard-positioned quarantine warning in `CrashRadio.tscn`; 32.55 s imported duration, with matching subtitle and transient ambience duck in development. Public builds fall back to static + subtitle because the file is excluded. |

All ambient, monster and horror effects use the existing Ambience or SFX bus. Positional one-shots use inverse-distance attenuation and configured maximum distances; the manager caps total 3D one-shots at six, horror one-shots at three, and managed positional loops at four. Horror stingers have a 1.5 s anti-overlap guard. Brief ambience ducking uses a transient `AudioEffectAmplify` on the Ambience bus and restores it to 0 dB; it does not write to user settings or alter the saved bus level. Audio players and loops pause with gameplay and are stopped by Chapter 1 cleanup.

The accident horn is a low-probability cue, not an automatic opening blast. The gate's existing `castle_gate_open` stream and animation are unchanged. Chapter transition cleanup stops forest ambience, horror one-shots and stalker loops; intro narration and `The-Last-Vow.mp3` remain untouched.

## Animation timing and hit rules

The zombie source clips contain no authored audio/contact markers. The existing primary and secondary attack hit fractions remain 43% of 4.63 s (about 1.99 s) and 57% of 2.63 s (about 1.50 s). Distinct growl/roar cues play at those contact times. Damage and the `attack_hit` signal occur only when range and line-of-sight checks succeed. `ForestStalker.successful_hit_audio_key` is an opt-in hook invoked only after a confirmed hit; it remains empty because none of the supplied recordings is a suitable short flesh/body impact. The footstep sequence follows movement state and speed, but exact left/right animation-frame contact sync awaits animation event markers and a short step recording.

## Tests and manual audition

- `res://tests/phase07_audio_integration_test.tscn` verifies all registry streams and durations, both non-repeating stinger variants, SFX routing, inverse-distance attenuation, configured ranges, one-shot overlap guard, transient ambience duck, pause/resume, independent loops, and cleanup.
- `res://tests/horror_audio_audition.tscn` is a developer-only scene with clickable positional previews for each new category. It is intentionally not referenced by release menu scenes or the curated Android export list.
- `res://tests/phase07_enemy_integration_test.tscn` verifies both distinct attack contacts and that a configured hit effect plays only after a successful hit, never on a miss.
- Existing Chapter 1, player, mobile controls, entrance gate and house gate regression scenes pass.

Headless runtime validates import, duration, routing, state and resource cleanup; it cannot establish the subjective sound quality or mix on speakers/headphones. Perform an in-editor listening pass in the audition scene and test Android device loudness before release.

## Remaining audio needs

- Short creature-specific breathing loop (replace or confirm the human female breathing source).
- Short flesh/body impact for successful monster hits.
- Authored footfall event markers or short individual footsteps suitable for frame-synchronized play/run loops.
- User should confirm the downloaded audio pack's provenance matches these Pixabay listings; local files do not carry creator/license metadata sidecars.

### Desktop performance sample after audio integration

Same Windows D3D12 Forward Mobile probe as the pre-audio sample, 1152x648, RTX 3050 Laptop GPU: dormant 49.1 FPS/4.54 ms process/1.02 ms physics; chase with managed positional loops 60.0 FPS/2.97 ms process/1.86 ms physics. Both chase samples have 96 draw calls and identical texture/video memory (265,744,384 / 3,041,521,664 bytes); rendered primitives and objects are unchanged relative to the prior geometry probe. The 0.85 ms higher physics reading is from one run and must not be treated as a stable mobile cost estimate. Android profiling is still pending.
