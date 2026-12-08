# 0013: saving in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 13 makes progress survive kills, damaged files and upgrades. The phase file is written for Unity. How it behaves is in [../save.md](../save.md).

## Decision

| Phase file | Built | Reason |
|---|---|---|
| Newtonsoft Json package | the engine's `JSON` | built in; whole numbers are restored after parsing |
| `ProfileData` value tree | `Dictionary` and `Array` | already an engine-free tree; unknown fields survive |
| `IProfileRepository` | the class `ProfileRepository`, in core | it only needs ports, so tests use it with a memory store |
| `CosmeticState` | a part of the profile tree | nothing uses cosmetics yet |
| `CommitAsync` and `CommitNow` with a lock | one synchronous `commit` | no threads, so no lock and no deadlock. Move off the main thread only if the phone shows over 4 ms |
| 2 s debounce for profile choices | written at the next commit point | nothing makes a choice yet; add it with the first screen that does |
| PlayerPrefs | `settings.cfg`, replaced atomically | Godot has no preference store |
| flush to disk | `flush()` only | the engine exposes no fsync: a kill is covered, a power cut is not proven |
| back up profile and settings | **Android backup off** | choosing files needs a Gradle build and rule files. Off means nothing leaves the device and consent is never restored. Revisit in Phase 31 with a privacy review |

A migration reports failure by returning `null`, since GDScript has no exceptions.

## Verification
`tests/unit/test_save.gd`, `test_migration.gd`, `test_settings_store.gd`, `tests/play/test_save_flow.gd`, `tools/ci/kill-during-commit.ps1`. The settings check requires backup to stay off.
