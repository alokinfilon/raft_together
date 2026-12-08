@tool
@abstract
class_name ContactZone
extends Area3D
## An area in a level that says when the raft touches it. It records the fact and nothing else:
## the referee decides what it means. Inert until the run composer constructs it.

## Unique within a run.
var entity_id := 0

var _sink: IContactSink


func construct(id: int, sink: IContactSink) -> void:
	entity_id = id
	_sink = sink
	body_entered.connect(_on_body_entered)


## What this zone says about itself.
@abstract func make_report() -> ContactReport


func _on_body_entered(body: Node3D) -> void:
	# the type identifies the raft: no names, tags or groups
	if body is RaftMotor:
		_sink.report(make_report())
