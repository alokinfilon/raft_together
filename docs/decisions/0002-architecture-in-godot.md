# 0002: how the architecture reads in Godot

- Date: 2026-12-07
- Initials: pending

## Context
The architecture and phase documents were written for Unity. Their product rules still apply; their engine terms do not.

## Decision
Read them with these substitutions. Where a rule cannot be enforced the same way, the row says how it is enforced instead.

| Unity wording | Godot reading |
|---|---|
| assembly definitions and their references (R-01 to R-04) | folders `src/core`, `src/gameplay`, `src/systems`, `src/ui`, `src/boot`, `src/dev`; a test reads every `preload` and class reference and fails on a forbidden direction |
| `Game.Core` has no engine references | `src/core` extends only `RefCounted` or `Resource` and touches no node, server or engine singleton; checked by the same test |
| namespaces | folder paths and `class_name` |
| MonoBehaviour, GameObject, prefab | node script, node, scene |
| ScriptableObject definitions | custom `Resource` files |
| `AppRoot` kept alive | the main scene is `bootstrap.tscn` and stays loaded; other scenes are added and removed under it. No autoload singletons (R-05) |
| `Signal<T>` hubs | `EventSignal` (`Signal` is a built-in type), so subscriptions have owners and can be counted; payloads are not generically typed |
| interfaces (`IClock`, `ILog`) | abstract classes with the same names |
| exceptions | none in GDScript: a script error ends the failing function and the engine logs it; expected failures return an `OpStatus.Value` |
| `UnityLogSink` | `EngineLogSink` |
| `FixedUpdate` (R-13) | `_physics_process` |
| `Time.timeScale`, `AudioListener.pause` (R-15) | `SceneTree.paused` and audio bus mute, written only by `PauseService` |
| `Awaitable`, `Task`, cancellation tokens (R-29) | `await` on signals, with a deadline and a cancel flag |
| `GAME_DEV` define (R-39) | `game_dev` feature tag on the dev export preset only |
| IL2CPP | not applicable |
| URP asset | project rendering settings |
| NUnit EditMode and PlayMode | headless test scripts; no third-party test add-on unless registered |
| Unity YAML merge tool | not needed: scenes are plain text |
| `Assets/_Project/` | repository root: `scenes/`, `src/`, `tools/`, `docs/`; folders appear with their first file |

## Consequences
The layer rules are enforced by a test, not by the compiler, so Phase 2 must write that test before the rules count.

## Verification
Phase 2 proves each check by breaking the rule on purpose.
