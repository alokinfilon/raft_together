# 0009: levels in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 9 moves levels, raft and tuning behind a catalogue so a level is data plus a scene. The phase file is written for Unity.

## Decision
How to make a level is in [../levels.md](../levels.md).

| Phase file | Built | Reason |
|---|---|---|
| editor tool to create and set up a level | `tools/new_level.gd` and a **Collect** button on `LevelRoot` | small, and works headless |
| content provider returns a typed fault | returns `null`; the load fails and is logged | no exceptions, and one way to fail |
| level lists are read-only | ordinary exported arrays | Godot has no read-only export; the validator compares them with the nodes |
| choose the start level in the editor | an export on the root of `play.tscn`, used by F6 | no editor plugin to maintain |
| result screen has Retry and Home | also **Next** after a win, home after the last level | otherwise level 2 cannot be reached |
| cancel a load | the Android back gesture during loading | there is no cancel button on a placeholder screen |
| test levels | under `tests/fixtures`, never packed into a build | tests must not depend on levels that will change |

Development builds may replace the catalogue and the content provider through `DevAccess` (tests use this). The old tuning replacement is gone: tuning is reached through a level. Release builds have no `DevAccess`.

Level 01 was shortened rather than the energy values changed: holding thrust all the time averages about 3 m/s, so a first course of 30 to 60 s must be short. Nobody has played either level.

## Verification
`tests/play/test_levels.gd`, `tests/unit/test_levels_data.gd`. A scripted driver finished both levels with no hits (about 50 s and 29 s). Not measured: load and retry times or memory on a phone.
