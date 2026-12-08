class_name EnergyChange
extends RefCounted

var value: float
var maximum: float
## 0 to 1.
var normalised: float:
	get:
		return value / maximum if maximum > 0.0 else 0.0


func _init(now: float, most: float) -> void:
	value = now
	maximum = most
