# 0014: content data in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 14 makes ids permanent and lets bad content fail the checks. The phase file is written for Unity. It was started with the Skeleton gate (Phase 13) not done.

## Decision

Retired ids live in `reserved_ids` of the game catalogue, which is what the checks enforce. [../asset-id-register.md](../asset-id-register.md) mirrors it and the checks require the two to agree.

| Phase file | Built | Reason |
|---|---|---|
| private serialised fields with read-only access | exported fields, and a test that a played run changes no definition | a Godot resource's exported fields are writable |
| lookup dictionaries built at boot | the catalogue is searched when a level is chosen | a handful of entries, never per frame |
| six validator classes and an import postprocessor | `tools/checks/content_rules.gd` beside the existing level, physics, layer, folder, settings and event rules; all run as tests | one file per concern would be mostly ceremony |
| id register button | `tools/new_level.gd` adds the level's row | there is no editor tool window |
| validators on an editor selection | not built; run the checks | |
| presets applied by folder on import | checks of the `.import` file by folder under `art/`; set them once in the editor | Godot has no per-folder presets |
| audio and model presets | not built; no such asset exists | audio in Phase 19, models with the first model |
| `ToRunRules` rejects bad ranges | `problems()`, checked before a level is composed | already so since Phase 7 |

The first remote key is the level load deadline: shipped 10 s, a source may set 5 to 30. There is no source and nothing is sent.

## Verification
`tests/unit/test_content_rules.gd`, `test_services.gd`, `tests/play/test_definition_snapshot.gd`.
