# 0011: who creates and frees run objects

- Date: 2026-12-08
- Initials: pending

## Context
Phase 11 fixes object lifetimes and adds pools for things spawned repeatedly. The phase file is written for Unity.

## Lifetimes
| Object | Created by | Owned by | Released by |
|---|---|---|---|
| level and its authored children | `RunComposer` | `RunScope` | disposal, after the pools |
| raft | `RunComposer` | `RunScope` | disposal |
| spawned hazards and pickups | `ActorPool`, for a spawner | the pool | return to the pool; freed with the run |
| level lease | `SceneFlow` | `SceneFlow` | level change or menu |

A scan allows `instantiate` in gameplay only in the composer and the pool. Never free a rented object: return it.

## Decision
| Phase file | Built | Reason |
|---|---|---|
| `ObjectPool<T>`, `ActorKey` | `ActorPool`, one for each spawner | Godot has no pool class, and one prefab a pool needs no key |
| `IPooledActor` | `ContactZone.reset_for_reuse` | everything pooled is a contact zone, alone or under a mover |
| inactive instances under a pool root | idle instances are out of the tree | out of the tree they cannot touch, move or draw |
| spawn on run time or on a trigger | run time only | no content needs a trigger, and it would need a new contact kind |
| seeded generator | seeded from the level id and the spawner's place in the level, so every attempt repeats | retry stays fair |
| low memory trims cosmetic instances | nothing done | there is no cosmetic pool until Phase 20 |
| memory growth and allocation measured | not measured | needs the phone |

Retry and level change wait two frames after disposing a run. One is not enough if the request arrives in a frame with no physics step; the tests cannot produce that case.

## Verification
`tests/play/test_pools.gd`, `tests/play/test_retry_leak.gd`. A bot run of grey-box level 1: pool size 2, most live 2, refused 0.
