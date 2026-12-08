@tool
class_name CheckpointMarker
extends ContactZone
## A point the raft can be put back at.

## Its place in the course, from 0.
@export var index := 0


func make_report() -> ContactReport:
	return ContactReport.new(ContactKind.Value.CHECKPOINT, entity_id, 0.0, index)
