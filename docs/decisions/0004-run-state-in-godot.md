# 0004: run state and pause in Godot

- Date: 2026-12-07
- Initials: pending

## Context
Phase 4 adds the run lifetime, pause and platform handling. Several parts of the phase file assume Unity.

## Decision

| Phase file | Built | Reason |
|---|---|---|
| post step in a `WaitForFixedUpdate` coroutine | the post step of tick N runs at the start of the next physics frame, before the next pre step | Godot delivers a step's contacts there; proved properly in Phase 8 |
| time scale and audio pause | `SceneTree.paused` and a mute of the master bus, written only by `PauseService`; the `World` node is pausable, everything else keeps running | decision 0002 |
| `RunScope.Own<T>` for disposables | `own(release)` takes a callable | no generics or `IDisposable` |
| random `RunId` created in Core | Core holds the value; the composer supplies the bytes | Core uses no engine randomness |
| development tools attach themselves | `src/boot/dev_seam/dev_access.gd` loads `src/dev/dev_tools_attach.gd` by path; this is the only allowed reference from outside `src/dev` | no autoloads and no start-up hook; both folders are left out of release builds |
| focus and pause callbacks in either order | resuming also counts as regaining focus | a missing focus notification must not leave the game paused for good |
| development panel takes a `DevTool` hold | no hold yet: the readout is not a panel | Phase 32 |
| logs flushed on suspend | nothing to flush | the engine log is written as it happens |

**Temporary:** the pause panel, the countdown and the system back handling in `AppRoot` (Escape on a computer). Back handling moves to the screen router in Phase 15.

This replaces the line in decision 0003 that the back gesture does nothing.

## Verification
`tests/unit/test_run_state.gd` (U-01 to U-03), `tests/play/test_run_lifetime.gd` (U-10 and the run lifetime).
