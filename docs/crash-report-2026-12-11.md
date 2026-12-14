# Android crash investigation, 11 December 2026

## Result

The game was killed by Android for running out of memory a few seconds after launch. Graphics memory grew without limit because **3D anti-aliasing (MSAA) was on while the 3D view was drawn at 0.8 scale**. The fix is to remove `anti_aliasing/quality/msaa_3d=1` from `project.godot`. It is applied, built as `builds/58/game-dev-0.1.0-58.apk`, installed on the test phone and verified.

One crash was found. No other crash occurred while testing all three levels.

## Setup

| Item | Value |
|---|---|
| Phone | vivo 1902, Android 9, MediaTek mt6765, PowerVR GE8320, 4 GB RAM, 720x1544 |
| Engine | Godot 4.7.2, GDScript, `gl_compatibility` (OpenGL ES 3), 3D scale 0.8 |
| APK | arm64-v8a only, minimum SDK 24, target SDK 36, debug signed, no permissions requested |

The investigation brief was written for Unity. IL2CPP, Mono, Addressables, AssetBundles, Gradle and plugins do not apply: the project uses no Gradle build and no Android plugins.

## Issue 1. Critical, fixed: graphics memory grows until Android kills the game

**What happened.** Graphics memory went from 19 MB to 940 MB about six seconds after launch, then the process disappeared. Within a second of the jump other apps received memory warnings (`onTrimMemory` levels 5, 10 and 15). There was no tombstone and the crash log was empty, because the process was killed rather than faulting.

**Cause.** `project.godot` combined `anti_aliasing/quality/msaa_3d=1` (added 10 December in commit `e5d6064`) with `scaling_3d/scale=0.8` (present since 7 December). On this phone memory then grows by about 500 MB a second. Why the driver does this was not established; the settings that trigger it were.

**Evidence.** Test builds measured on the phone with `dumpsys meminfo`.

| Build | MSAA | 3D scale | Scenery | Graphics memory |
|---|---|---|---|---|
| As shipped | on | 0.8 | yes | passed 1.2 GB, still rising |
| No scenery | on | 0.8 | no | passed 1.4 GB, killed after 10 s |
| MSAA at full scale | on | 1.0 | no | steady, 115 MB |
| MSAA off | off | 0.8 | no | steady, 93 MB |
| Fixed, full game | off | 0.8 | yes | steady, 175 to 240 MB |

MSAA with full scale was not tried with scenery.

**Reproduce.** Install a build with both settings on this phone and open it. No input is needed.

**Fix.** Remove the MSAA line. This was chosen over scale 1.0 because it also costs the graphics chip less. Do not turn MSAA back on without testing on a PowerVR phone.

**Risk.** Crash on launch. Other phones were not tested.

## Issue 2. High, fixed: 16 frames a second

The in-game readout showed 15 to 17 fps against its cap of 30. Profiling on the phone, turning one thing off at a time, found three costs: the scenery's triangles, the sky shader working out mountains and clouds for every pixel, and the engine's lighting and fog.

**Fix.**

- Models are simplified when the scenery is built (`tools/levels/scenery_builder.gd`): about half the triangles in view.
- The sky is painted once into a picture (`tools/bake_sky.gd`).
- Scenery has its own shader, which lights each corner and adds the haze itself (`art/environment/scenery.gdshader`). The water adds the same haze, and the engine's fog is off.

The 3D scale stays at 0.8 and the look is almost unchanged. Bear, raft, coins and rollers no longer get far haze.

**Measured.** Level 1 went from 15 to 35 to 37 fps with the cap lifted, at four places on the course. The installed `builds/59` shows 30 fps while pushing, with 161 MB of graphics memory. Levels 2 and 3 were rebuilt the same way but not measured on the phone.

**If scenery changes:** re-run `tools/dress_level.gd` for each level. If the sky shader changes, re-run `tools/bake_sky.gd`. If the sun in `play.tscn` is turned, change `to_sun` in the scenery shader.

## Issue 3. Medium, open: sound effects during a run never play

`src/boot/root/audio_director.gd`: `bind_run()` calls `unbind_run()`, which disposes `_run_bag`. A disposed `SubscriptionBag` stays disposed (`src/core/common/subscription_bag.gd`), so every later `add()` cancels the subscription at once. Hit, coin, checkpoint, boost, start, win and lose sounds are affected. Found and confirmed by reading the code, not by listening.

**Reproduce:** play any level and collect a coin. **Fix:** in `unbind_run()`, after disposing, set `_run_bag = SubscriptionBag.new()`.

## Issue 4. Medium, open: all levels load at start-up and stay loaded

`bootstrap.tscn` references the catalogue, which references every level definition, and `LevelDefinition.prefab` is a direct scene reference. All scenery (about 100 MB before the fix for issue 2, less now, not remeasured) is therefore in memory at the menu, and grows with each level added. It did not cause this crash, but could get the game killed on 2 to 3 GB phones.

**Fix:** store the level as a path and load it when chosen, releasing it afterwards.

## Issue 5. Low, open: APK is large

It was about 32 MB on 9 December; build 59, with the lighter scenery, is 122 MB. The export includes all resources, including source models and textures under `art/environment` that the game does not use. **Fix:** exclude them in `export_presets.cfg`, then check every level still draws.

## Issue 6. Low, open: dev build controls overlap

"Pause" and "dev", "Privacy" and "dev save", and the coin count and the debug readout overlap on this screen. The coin count may need checking in a release build.

## Issue 7. Low, unverified: Back does nothing on the boot error screen

Reported by the code review and not checked. It only matters if start-up fails.

## What was tested

On the phone, with the fix: all three levels (under a minute of play each), pause, Back, leaving and returning three times, restarting level 1 four times (memory did not grow), and winning to move to the next level.

Every script under `src/` was reviewed for crashes and leaks, with no other crash problem found. Level scenes and scenery files were only scanned; `tests/` and `tools/` were not reviewed. All 340 automated tests pass.

## Not covered

- Other phones, including 32-bit ones, which cannot install this APK.
- A full level played from start to finish by hand, and long sessions.
- A release build. The APK tested is a debug-signed dev build.
