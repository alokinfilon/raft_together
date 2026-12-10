# 0006: raft and camera in Godot

- Date: 2026-12-08
- Initials: pending

## Context
Phase 6 puts a moving raft behind the input boundary. The phase file is written for Unity. Its start check requires the prototype fun gate to be passed.

## Decision

**The fun gate was skipped, not passed.** No playtest was run. Work went ahead on the request for the next phase, after the gate was pointed out. Defaults carried forward: control scheme A, hold to thrust, landscape. The handling numbers in `data/rafts/raft_basic_01.tres` are first targets to be tuned by feel.

- The raft is a rigid body moved only by forces. Height, pitch and roll are locked, so it cannot sink or flip. Phase 8 owns the real water model.
- The physics engine is **Jolt**. With the default engine, pausing from a button and resuming logged an engine error (`self_list.h`, `Condition "p_elem->_root" is true`) with any moving body; an empty project reproduced it and Jolt did not.
- Physics interpolation is on. The camera follows the interpolated transform.

| Phase file | Built | Reason |
|---|---|---|
| `RaftReadout` | speed and granted-thrust lines in the run readout | one corner is enough |
| `PrefabReferenceCheck` | tests in `tests/unit/test_raft_content.gd` | tests are already the gate |
| ticker asserts the motor is constructed | the composer refuses to build a run with anything missing; an unconstructed motor does nothing | one place decides |
| placeholder raft | its meshes became the raft's `Visual`; the rocking script is deleted | the motor owns movement |

## Verification
`tests/play/test_raft_motion.gd`, `tests/unit/test_raft_content.gd`. How it feels was not judged.

## Change, 2026-12-10: the rider is the engine
Steer moves the rider round the tube; thrust pushes the raft directly away from the rider. The raft no longer turns, and drag is the same in every direction. `lateral_drag`, `steering_torque` and `angular_drag` in the raft definition are no longer used. The handling was not playtested.
