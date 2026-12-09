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

## Update: debug menu, report and release scan (2026-12-09)
- `src/dev/menu/debug_menu.gd` is the one door on a phone (a "debug" button; F10 in the editor). It holds the game while open (`DEV_TOOL`), jumps to any level from the menu or from inside a run (locks do not apply), and writes a report. The level buttons are made on each opening because the catalogue is not loaded when the menu is made.
- `src/dev/menu/diagnostics_report.gd` writes `user://reports/report-<n>.txt`: build, commit, variant, level, app state, run phase, energy, hits, checkpoint, tick, intent, pools, pause holds, frame cap, active save fault. No device identifier, no profile contents, no typed text. There is no log ring in it, because no log sink keeps one yet.
- `tests/unit/test_release_scan.gd`: no scene or resource reaches `src/dev`, `src/boot/dev_seam` or `tests/`; and the release preset leaves out every development folder. The scan is proven on a seeded violation.
- `docs/qa/bug-template.md` explains how to get the report.

Still not built: the performance overlay, event inspector and log console panels (the existing state readout and signal diagnostics remain separate), the faulting wrappers for content, consent, analytics and crash reporter, the fault preferences read at boot, the post-build absence check on the APK (done by hand each build), the save inspector, the three-finger long press, and every phone demonstration.

Tests: `tests/play/test_debug_menu.gd`.
