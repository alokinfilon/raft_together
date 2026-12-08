# 0008: physics rules in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 8 fixes the physics rules before levels depend on them. The phase file is written for Unity. Its start check wants the build run on the phone and prototype decisions recorded; no playtest was run and no phone run has been reported.

## Decision
The settings and conventions are in [../physics-settings.md](../physics-settings.md).

| Phase file | Built | Reason |
|---|---|---|
| global layer matrix | one layer and a fixed mask per object, with a test over every scene | Godot has no matrix |
| editor validator and sandbox scene | `tools/checks/physics_rules.gd` run by tests; test worlds built in the tests; the editor draws shapes | tests are already the gate |
| profiler markers | none | GDScript cannot add engine profiler markers |
| 100 passes in one lane | 100 rafts and gates side by side | same cases, seconds instead of minutes |
| 60 s of random input | 12 rafts for 5 s each | tests run in real time |
| trigger entered in tick N is judged in tick N | judged in the post step of the tick that **reports** it | for a driving raft Jolt reports one tick after the entering step |

Added to Phase 7's output: `IContactSink`, which that phase listed and missed.

The speed cap trims the force so a step cannot carry the raft past it, rather than cutting the velocity afterwards.

## Verification
`tests/play/test_physics.gd`, `tests/unit/test_physics_rules.gd`. Not measured: memory per tick, physics time, anything on a phone.
