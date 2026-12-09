# Environment

| Item | Value |
|---|---|
| Engine | Godot 4.7.2 stable, standard build (GDScript) |
| Renderer | Compatibility (OpenGL ES) |
| JDK | 17 |
| Android minimum / target API | 24 / 36 (from the 4.7.2 prebuilt export template; recheck store rules before release) |
| Architecture | arm64-v8a only |
| Application id | `com.example.game` placeholder; `.dev` suffix for the dev variant |
| Orientation | landscape, both directions |
| Physics | 50 ticks per second, at most 5 steps per frame (initial target) |
| 3D render scale | 0.8, no MSAA (initial target) |

## Test phone

| Item | Value |
|---|---|
| Model | vivo 1902 |
| Android | 9 (API 28) |
| RAM | about 4 GB |

The reference device in the plan is about 3 GB of RAM. This phone is a stand-in until one is chosen.

## Build 2, Phase 1 (2026-12-07)

| Item | Result |
|---|---|
| APK | 27.0 MB, arm64-v8a, built from a clean tree in about 15 s |
| Permissions | none requested |
| On the phone | installs; check scene visible in landscape; home and reopen keeps the same process; no error lines from the app |
| Cold start | scene visible within 6 s after a forced stop; the first launch after installing took longer (not measured) |
| Log noise | warnings that RGBAFloat textures are converted to RGBAHalf; no visible effect |

## Builds 3 to 5, Phase 2 (2026-12-07)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 3 | dev | 27.0 MB | yes | yes |
| 4 | qa | 25.3 MB | yes | no |
| 5 | release | 25.3 MB | no | no |

No permissions in any of them. All install on the test phone and show the check scene. The first launch after installing can stay on the launch screen for more than 10 s; **start time is not measured properly yet.**

Tests: 25 of 25, under 1 s.

## Builds 6 to 8, Phase 3 (2026-12-07, commit efa5eae)

| Build | Variant | Size | Development seam inside | Debuggable |
|---|---|---|---|---|
| 6 | dev | 27.1 MB | yes | yes |
| 7 | qa | 25.4 MB | yes | no |
| 8 | release | 25.4 MB | no | no |

No permissions in any of them. All three install on the test phone. **Launch, play and return are not verified on the phone**: it disconnected before the check. Boot stage durations on the device are therefore not recorded.

Tests: 47 of 47. Removing one `AppRoot` reference from `bootstrap.tscn` makes the build fail with no APK.

## Builds 9 to 11, Phase 4 (2026-12-07, commit 5796435)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 9 | dev | 27.1 MB | yes | yes |
| 10 | qa | 25.4 MB | yes | no |
| 11 | release | 25.4 MB | no | no |

No permissions. **Not installed or run on the phone** (not connected). Interruptions, the back gesture, the 30 fps cap, screen sleep and retry time are all unverified on a device.

Tests: 64 of 64. A second `_physics_process` in gameplay fails the checks.

## Builds 12 to 14, Phase 5 (2026-12-07, commit d8fff8e)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 12 | dev | 27.2 MB | yes | yes |
| 13 | qa | 25.4 MB | yes | no |
| 14 | release | 25.4 MB | no | no |

No permissions. **Not installed or run on the phone** (not connected): two-finger use, both landscape rotations, control reach and the interruption checks are unverified.

Tests: 79 of 79. In a focused window on the laptop, touch, mouse and keys all reached the run through the engine's input pipeline.

## Builds 15 to 17, Phase 6 (2026-12-08, commit 7f0d5a1)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 15 | dev | 27.2 MB | yes | yes |
| 16 | qa | 25.4 MB | yes | no |
| 17 | release | 25.4 MB | no | no |

No permissions. Build 15 **installed on the phone but not run** (screen locked). Handling, frame rate and everything listed for Phases 3 to 5 are unverified on a device.

Tests: 96 of 96. On the laptop, from rest with full thrust: 5.2 m/s after 1 s, 7.0 after 2 s, 7.6 after 3 s. One second of full steer at speed turns 63 degrees. Three seconds of coasting covers 5.3 m.

## Builds 18 to 20, Phase 7 (2026-12-08, commit 8fcdc02)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 18 | dev | 27.2 MB | yes | yes |
| 19 | qa | 25.5 MB | yes | no |
| 20 | release | 25.5 MB | no | no |

No permissions. Build 18 **installed on the phone but not launched by the build step** (the phone was in use). A full run, both outcomes and interruption during the countdown and recovery are unverified on a device.

Tests: 128 of 128. On the laptop, 3 s of thrust and one hit leave 54 energy; holding thrust at empty gives short bursts.

## Builds 21 to 23, Phase 8 (2026-12-08, commit fe95f35)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 21 | dev | 27.2 MB | yes | yes |
| 22 | qa | 25.5 MB | yes | no |
| 23 | release | 25.5 MB | no | no |

No permissions. Build 21 **installed on the phone but not launched by the build step** (the phone was in use). Tick order (G-12), smoothness and frame rate are unverified on a device.

Tests: 146 of 146. On the laptop the order probe passed.

## Builds 24 to 26, Phase 9 (2026-12-08, commit 7cb4b92)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 24 | dev | 27.3 MB | yes | yes |
| 25 | qa | 25.5 MB | yes | no |
| 26 | release | 25.5 MB | no | no |

No permissions. Both levels and the catalogue are packed; tests, tools and docs are not. Build 24 **installed on the phone but not launched by the build step** (the phone was in use). Level load, retry and home are unverified on a device, and the 20-cycle test has not been run.

Tests: 164 of 164. On the laptop a level loaded in under 100 ms.

## Build 27, audit fixes (2026-12-08, commit 50d1f31)

Dev only. 167 of 167 tests. **Installed on the phone but not launched** (the phone was in use), so the screen sleeping on the menu is unverified on a device.

## Builds 28 to 30, Phase 10 (2026-12-08, commit 2848850)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 28 | dev | 27.3 MB | yes | yes |
| 29 | qa | 25.6 MB | yes | no |
| 30 | release | 25.6 MB | no | no |

No permissions. Hazards and pickups are packed; tests, tools and docs are not. Build 28 **installed on the phone but not launched by the build step** (the phone was in use). Winning, losing, retry and how touches match what is seen are unverified on a device.

Tests: 184 of 184, in nine of ten further runs. The other run is void: the laptop went into standby during it and tests timed out.

## Builds 31 to 33, Phase 11 (2026-12-08, commit 1b910bd)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 31 | dev | 27.3 MB | yes | yes |
| 32 | qa | 25.6 MB | yes | no |
| 33 | release | 25.6 MB | no | no |

No permissions. Retry time and memory growth over ten retries are not measured on a device.

Tests: 198 of 198.

## Builds 34 to 36, Phase 12 (2026-12-08, commit 51200ef)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 34 | dev | 27.3 MB | yes | yes |
| 35 | qa | 25.6 MB | yes | no |
| 36 | release | 25.6 MB | no | no |

No permissions. Android backup is off in all three. The release has no signal diagnostics. Build 34 **installed on the phone but not launched** (the phone was in use). Ten retries on QA and a release with no event log lines are unverified on a device.

Tests: 208 of 208.

## Builds 37 to 39, Phase 13 (2026-12-08, commit 35c54b9)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 37 | dev | 27.3 MB | yes | yes |
| 38 | qa | 25.6 MB | yes | no |
| 39 | release | 25.6 MB | no | no |

No permissions. Android backup off. The release has no stress driver. Build 37 **installed on the phone but not launched** (the phone was in use).

Tests: 239 of 239. On the laptop the game was killed 20 times while saving: 19 loaded the main file, one recovered from the backup, none lost an earlier result. **Not done on the phone:** the Skeleton gate, D-02 to D-05, D-08 dry run, D-09, and save timings.

## Builds 43 to 45, Phase 15 (2026-12-08, commit a535359)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 43 | dev | 27.4 MB | yes | yes |
| 44 | qa | 25.6 MB | yes | no |
| 45 | release | 25.6 MB | no | no |

No permissions. Android backup off. Build 43 **installed on the phone but not launched** (the phone was in use). Builds 40 to 42 are void: the laptop went into standby during them.

Tests: 264 of 264. **Not done on the phone:** safe area, back gesture and readability of the screens.

## Integration audit of Phases 0 to 15 (2026-12-08, commit ee5523f)

Six small defects found and fixed. Tests: 268 of 268. On the laptop the game was played through both levels over three launches, including a damaged save, with no engine errors. Builds 43 to 45 do **not** contain these fixes.

## Builds 46 to 48, Phase 16 (2026-12-08, commit d1c781d)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 46 | dev | 27.7 MB | yes | yes |
| 47 | qa | 26.0 MB | yes | no |
| 48 | release | 26.0 MB | no | no |

No permissions. Android backup off. Build 46 **installed on the phone but not launched** (the phone was in use).

Tests: 282 of 282. **Not done on the phone:** the menu loop in airplane mode, back on every menu screen and popup, both landscape directions, lock and unlock with a popup open.

## Builds 49 to 51, Phase 17 (2026-12-08, commit 0143157)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 49 | dev | 27.7 MB | yes | yes |
| 50 | qa | 26.0 MB | yes | no |
| 51 | release | 26.0 MB | no | no |

No permissions. Android backup off. Build 49 **installed on the phone but not launched** (the phone was in use).

Tests: 295 of 295. **Not done on the phone:** the two-thumb test, interruptions during a run, controls inside the safe area, memory allocated per frame, and a first-time player.

## Builds 52 to 54, Phases 27 to 33 review (2026-12-09, commit 0cb292e)

| Build | Variant | Size | Development code inside | Debuggable |
|---|---|---|---|---|
| 52 | dev | 28.1 MB | yes | yes |
| 53 | qa | 26.4 MB | yes | no |
| 54 | release | 26.4 MB | no | no |

No permissions. Android backup off. **Not installed:** the phone was not connected.

Tests: 312 of 312 on each build. The first release run (build 54) failed 5 timing tests after taking 51 minutes instead of 3.5 (the laptop stalled); the rerun alone passed 312 of 312.

**Not done on the phone:** Levels 1 to 3, the 60 FPS switch, the Privacy screen, the dev panel, the Phase 28 screen walk and network note.
