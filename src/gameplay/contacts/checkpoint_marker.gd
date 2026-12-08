@tool
class_name CheckpointMarker
extends Area3D
## A point the raft can be put back at. A shell until Phase 10 adds its contacts.

## Its place in the course, from 0.
@export var index := 0

## Given by the run composer; unique within a run.
var entity_id := 0
