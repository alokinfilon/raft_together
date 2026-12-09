# 0032: the dev panel holds the game

- Date: 2026-12-09
- Initials: pending

## Context
The dev button and panel in a run (`RunCheats`) kept the game running while a tester used them.

## Decision
Opening the panel takes a `PauseReason.DEV_TOOL` hold; closing it, pressing one of its buttons, leaving the run or leaving the tree gives it back. The panel is absent from release builds.

## Consequences
The rest of Phase 32 (debug menu, overlay, level jump, fault decorators, report export, release scene scan, bug template) is not built. The dev button sits at a fixed position and can overlap the HUD on small or notched screens.

## Verification
`test_the_dev_panel_holds_the_game_and_gives_it_back` in `tests/play/test_run_rules.gd`.
