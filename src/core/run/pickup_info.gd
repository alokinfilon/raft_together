class_name PickupInfo
extends RefCounted

var entity_id: int
var energy_delta: float
## The tick it was judged in.
var tick: int


func _init(entity: int, energy: float, at: int = 0) -> void:
	entity_id = entity
	energy_delta = energy
	tick = at
