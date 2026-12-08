class_name PickupInfo
extends RefCounted

var entity_id: int
var energy_delta: float


func _init(entity: int, energy: float) -> void:
	entity_id = entity
	energy_delta = energy
