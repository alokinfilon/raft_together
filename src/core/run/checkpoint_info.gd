class_name CheckpointInfo
extends RefCounted

var index: int
var entity_id: int
## The tick it was judged in.
var tick: int


func _init(checkpoint: int, entity: int = 0, at: int = 0) -> void:
	index = checkpoint
	entity_id = entity
	tick = at
