class_name HazardHitInfo
extends RefCounted

var entity_id: int
## Hits so far in this run, this one included.
var hit_count: int
var energy_delta: float


func _init(entity: int, hits: int, energy: float = 0.0) -> void:
	entity_id = entity
	hit_count = hits
	energy_delta = energy
