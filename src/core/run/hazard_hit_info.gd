class_name HazardHitInfo
extends RefCounted

var entity_id: int
## Hits so far in this run, this one included.
var hit_count: int


func _init(entity: int, hits: int) -> void:
	entity_id = entity
	hit_count = hits
