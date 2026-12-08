@tool
class_name HazardComponent
extends Area3D
## Something that must not be hit. A shell until Phase 10 adds its contacts.

@export var energy_delta := -10.0

## Given by the run composer; unique within a run.
var entity_id := 0
