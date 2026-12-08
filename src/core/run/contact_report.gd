class_name ContactReport
extends RefCounted
## A fact from the world. What it means is decided by the referee.

var kind: ContactKind.Value
## Unique within the run.
var entity_id: int
var energy_delta: float
var checkpoint_index: int


func _init(what: ContactKind.Value, entity: int = 0, energy: float = 0.0, checkpoint: int = -1) -> void:
	kind = what
	entity_id = entity
	energy_delta = energy
	checkpoint_index = checkpoint
