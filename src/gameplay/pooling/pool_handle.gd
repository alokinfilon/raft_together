class_name PoolHandle
extends RefCounted
## Names one life of one pooled object. After it is returned the handle is stale, even when
## the same object has been handed out again.

var slot: int
var generation: int


func _init(at: int, life: int) -> void:
	slot = at
	generation = life
