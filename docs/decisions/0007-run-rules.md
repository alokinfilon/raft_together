# 0007: run rules

- Date: 2026-12-08
- Initials: pending

## Context
Phase 7 writes the rules of one run. Its start check wants the failure and refill rules chosen from the prototype. No playtest was run (decision 0006) and no choice was given, so the plan's defaults apply.

## Decision
All values are in `data/tuning/tuning_default.tres` and are untuned.

| Question | Default |
|---|---|
| What a hit does | costs time (1.5 s of recovery, steering only) and energy |
| Hits that lose the run | unlimited (`attempt_limit` 0) |
| Finish and losing hit in one tick | win |
| Refill | passive, 8 a second after 0.75 s without thrust, plus pickups |
| Empty energy | thrust stops; the run goes on |
| Energy | 100; thrust costs 12 a second |
| Countdown | 3 s |
| Action press, checkpoints across restarts | unused; not kept |

**So in normal play a run cannot yet be won or lost**: there is no finish or hazard in the world until Phase 10, and no attempt limit. Development buttons supply both.

- After running empty, thrust stays off until energy is back to 10. This stops it stuttering at zero.
- One tick counts one hit. Further hits fall in the recovery that the first one starts.

| Phase file | Built | Reason |
|---|---|---|
| immutable `RunRules` with a checking constructor | a plain object with `problems()`; the composer refuses a run with any | GDScript has no exceptions or read-only fields |
| `TryTakeRespawn(out index)` | `take_respawn()` returns the index or `NO_RESPAWN` | no out parameters |
| `EnergyModel.Set` | `set_value` | `set` is an engine method |
| `BuildConfig` countdown | removed; it is a rule | one owner |
| result screen | holds the pause with reason `RESULT`; no pause menu over it | as every popup does (decision 0005) |

## Verification
`tests/unit/test_run_referee.gd` (U-04 to U-09), `tests/unit/test_tuning_profile.gd`, `tests/play/test_run_rules.gd`. Memory per tick was not measured.
