# 0010: contacts in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 10 connects the world to the rules, so a level can be won and lost. The phase file is written for Unity. The playtest that was to choose the failure rule was skipped (0006), so it is a default.

## Decision
Touches become facts in `ContactZone` areas, are held by `ContactResolver` and judged only by `RunReferee`. The grey-box levels now lose at the third hit (`tuning_default.tres`, a test value).

| Id | What | Cost |
|---|---|---|
| `hazard.greybox.block` | a solid rock | one hit, 10 energy |
| `hazard.greybox.sweeper` | a log swinging across; passes through the raft | one hit, 10 energy |
| `hazard.greybox.outofbounds` | a whirlpool | one hit, 10 energy, back to the checkpoint |
| `pickup.greybox.energy` | a bean | gives 25 energy |

| Phase file | Built | Reason |
|---|---|---|
| `RaftContactRelay` marks the raft | the zone checks the body is a `RaftMotor` | the type already identifies it |
| definitions name their prefab | a prefab names its definition only | Godot cannot load two resources that name each other |
| resolver sorts by kind and id | the referee sorts, as since Phase 7 | one place decides the order |
| `IRunBoundSource` beside `IIntentSource` | it extends `IIntentSource` | GDScript has single inheritance |
| kinematic body for a moving hazard | the area is moved by `LinearMoverComponent` | the sweeper does not push the raft |
| nightly bot job | the bot finishes every level inside the normal checks, four times faster than life | there is no build runner |
| finish and checkpoint prefabs | still built by `level_builder.gd` | nothing places them by hand yet |

A respawn resets the input, as the phase file says: a finger already down does nothing until it is lifted and pressed again.

Touching a hazard again needs leaving it first. A raft still against the rock when recovery ends takes no second hit.

## Verification
`tests/play/test_contacts.gd`, `tests/play/test_run_completion.gd`. The bot found that the obstacle test course had its finish behind the end wall (Phase 9); the gate was moved. Not measured: memory per tick, contact time, anything on a phone.
