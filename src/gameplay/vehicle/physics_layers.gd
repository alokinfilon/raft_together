class_name PhysicsLayers
extends RefCounted
## The physics layers, as bit values. Godot has no global matrix: every collision object
## carries one layer and the mask listed here for it. Tests hold every scene to this.

const RAFT := 1
const HAZARD := 2
const PICKUP := 4
const RUN_TRIGGER := 8
const ENVIRONMENT := 16
const VISUAL := 32

const MASKS := {
	RAFT: ENVIRONMENT | HAZARD,
	HAZARD: RAFT,
	PICKUP: RAFT,
	RUN_TRIGGER: RAFT,
	ENVIRONMENT: 0,
	VISUAL: 0,
}
