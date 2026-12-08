# Physics settings and conventions

Engine: Godot 4.7.2, Jolt Physics. "Checked" means a test or project check fails if it changes.

## Settings

| Setting | Value | Why | Checked |
|---|---|---|---|
| `physics/common/physics_ticks_per_second` | 50 | steady 20 ms rules step; initial target, needs the phone | yes |
| `physics/common/max_physics_steps_per_frame` | 5 | at most 0.1 s of catch-up; the rest of a hitch is dropped | yes |
| `physics/common/physics_interpolation` | on | smooth motion at 30 fps over 50 Hz | yes |
| `physics/3d/physics_engine` | Jolt Physics | decision 0006 | yes |
| `physics/common/physics_jitter_fix` | 0.5 (default) | no reason to change yet | no |
| `physics/3d/run_on_separate_thread` | off (default) | the tick order below assumes it | no |
| `physics/3d/default_gravity` | 9.8 (default) | unused: the raft's gravity scale is 0 | no |
| Jolt velocity and position steps | 10 and 2 (default) | enough for one raft against walls | no |
| Jolt penetration slop and speculative distance | 0.02 m (default) | contacts may start 2 cm early | no |
| Jolt continuous collision threshold and penetration | 0.75 and 0.25 (default) | the raft has continuous collision on | no |
| Jolt sleeping | allowed (default) | the raft itself never sleeps | no |

## Layers

Godot has no global collision matrix. Each collision object has **one** layer and the mask listed for it in `src/gameplay/vehicle/physics_layers.gd`.

| Layer | Name | Mask | Kind |
|---|---|---|---|
| 1 | raft | environment, hazard | rigid body |
| 2 | hazard | raft | area or body |
| 3 | pickup | raft | area |
| 4 | run_trigger | raft | area |
| 5 | environment | nothing | solid body |
| 6 | visual | nothing | no collision |

So the only pairs are raft with hazard, pickup, run trigger and environment. Rafts do not hit each other.

## Water and support

The raft is a rigid body moved only by forces, with height, pitch and roll locked. The water surface is scenery and reports nothing. No buoyancy.

## Colliders

- Primitive shapes first, simple convex second, never concave.
- Collision object and shape on the root; meshes on a `Visual` child that never carries a shape.
- One unit is one metre; collision objects are not scaled.
- Moving obstacles are posed from run time through `IRunMover`, never by animation or tween.
- Collision matches what the player sees.
- A new level's course runs towards -Z.
- To see shapes while playing: editor menu Debug, Visible Collision Shapes.

## Speed and tunnelling

- The raft's planar speed is capped at `max_speed` (12 m/s), including pushes from outside.
- Every run trigger and hazard is at least **2 x fastest speed x tick** thick across its thinnest horizontal side, however it is turned: 0.48 m now. A moving hazard needs the closing speed; the check knows only raft speeds so far.
- `tools/checks/physics_rules.gd` checks every scene under `scenes/`.

## Order of a tick

1. Pre step (`RunTicker`): sample input, gate it, apply forces, pose movers.
2. The engine steps.
3. At the start of the next physics frame, contact signals arrive and are buffered in `ContactResolver`.
4. Post step (the same `RunTicker`, first thing): flush the buffer, then the referee judges the tick.

Jolt finds contacts at the **start** of a step. So a moving obstacle posed into the raft is reported in that same tick, while a raft driving into something is reported **one tick (20 ms) after** the step that moved it there.

## Engine upgrade checklist

Run all tests, and in particular:
- **G-12**, the tick order (`tests/play/test_physics.gd`), plus the "order probe" development button on a phone.
- The tunnelling and wall tests in the same file.
- Pause and resume with a moving raft, watching the log for engine errors (decision 0006).
