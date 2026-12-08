@tool
class_name PickupComponent
extends Area3D
## Something worth collecting. A shell until Phase 10 adds its contacts.

@export var energy_delta := 25.0

## Given by the run composer; unique within a run.
var entity_id := 0
