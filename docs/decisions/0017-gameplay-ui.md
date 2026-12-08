# 0017: gameplay UI in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 17 replaces the temporary controls, readout, pause panel and result panel.

## Decision

- The HUD is one scene on the HUD canvas with one `HudPresenter` per run, disposed with the run. The touch controls are the widgets of Phase 5 (scheme A), now part of that scene.
- Pause and result are router screens, made at start. The pause screen owns its pause hold from entering to leaving. This closes the deviation of decision 0015.
- Resume counts down **1.5 s** with the game still held; back or leaving the app stops the count.
- The result screen follows the end of a run by **1.5 s**. The result is applied and written before the wait. A screen for a run already left is dropped.
- Leaving a run from the pause menu asks once. Back on the result screen goes to the menu.
- The player is told about a failed save after the **third** in a row (decision 0013), not the second the phase file assumes.
- `RunReferee` already had the countdown, hit count and attempt limit the HUD reads; nothing was added.

Not measured: memory allocated per frame with the HUD, and draw calls. Both need the phone.

## Verification
`tests/play/test_run_ui.gd`, and the run tests of earlier phases moved to the new screens.
