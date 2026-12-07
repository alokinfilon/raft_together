class_name PhaseChange
extends RefCounted

var from: RunPhase.Value
var to: RunPhase.Value


func _init(previous: RunPhase.Value, next: RunPhase.Value) -> void:
	from = previous
	to = next
