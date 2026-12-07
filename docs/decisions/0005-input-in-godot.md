# 0005: input in Godot

- Date: 2026-12-07
- Initials: pending

## Context
Phase 5 defines the one boundary through which anything controls the raft. The phase file is written for Unity's Input System, and the control scheme was not chosen after the prototype.

## Decision

- Control scheme **A** (steer left, thrust right) with **hold** thrust: the plan's defaults, not a playtest result.
- The actions `run_steer_left`, `run_steer_right`, `run_thrust` and `run_action` are in the project's input map. On-screen controls send them as events; keys are bound to the same actions.

| Phase file | Built | Reason |
|---|---|---|
| separate touch and keyboard sources | one `TouchIntentSource` fed by both | both arrive as the same actions |
| `Run` map disabled while a popup is up | presses are ignored while the tree is paused, and the controls let go | every popup and cover takes a pause hold |
| action asset plus `UI` map | engine input map; Godot's built-in `ui_*` actions cover menus | no separate asset type |
| zero allocation per sample | a small `RaftIntent` is created per tick | GDScript has no value types for this; reference counted, no collector. Not measured |
| separate intent readout | extra lines in the run readout | one corner is enough |

As the design says, input is reset when the countdown ends, so a thumb already on the button does nothing until it presses again.

## Verification
`tests/unit/test_intent.gd`, `tests/play/test_intent_sampling.gd`. The banned-call check refuses `Input.` outside `src/systems/input`, `src/ui/widgets` and `src/dev`.
