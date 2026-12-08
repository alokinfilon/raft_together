# 0015: UI framework in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 15 gives screens one router, text from a table and a safe area. The phase file is written for Unity. It was started with the Skeleton gate (Phase 13) not done.

## Decision

Screens go through `ScreenRouter` (`src/ui/navigation`): menu, confirm and notice so far. Covering a screen does not end it. Questions and messages go through `ScreenPrompts`, one at a time. The four canvases are the `CanvasLayer`s already in `bootstrap.tscn`; the reference size is 1920 x 1080, stretched to keep height and widen.

All player text is in `data/text/text.csv` and read through the engine's translation tables. The generated `.translation` file is committed so a fresh checkout has it. Accented, longer text for finding misses: run a development build with `--pseudo-text`.

| Phase file | Built | Reason |
|---|---|---|
| `TableTextSource` over a TSV, `LocalizedLabel`, `PseudoTextSource` | `EngineTextSource` over the engine's translations; labels translate their key themselves | built into Godot |
| `Get(key, args)` | `text_for(key)` | nothing formats text yet |
| `BackInput`, `OpenPause` behaviour | the back handling already in boot | one receiver is enough |
| style kit prefabs, `StatePanel` | not built | no screen needs them yet; with Home and level choice in Phase 16 |
| font asset and sprite atlas | engine default font, no sprites | no art yet |
| loading screen minimum of 0.3 s | none | loads are under 0.1 s on the laptop; add with real content |
| back ignored while loading | back cancels the load, as since Phase 9 | a stuck load needs a way out |
| two UI validators | `tools/checks/ui_rules.gd`: table, every key used, no literal text in screen scenes | |

## Deviation, closed in Phase 17 (decision 0017)
The placeholder pause and result panels open and close themselves, outside the router.

This closes the placeholder-menu deviation of decision 0003: the menu is now a routed screen. The start-up error panel needs no exception: it holds keys, which show as themselves if the table cannot load.

## Verification
`tests/unit/test_screen_router.gd`, `test_ui_rules.gd`, `tests/play/test_screens.gd`.
