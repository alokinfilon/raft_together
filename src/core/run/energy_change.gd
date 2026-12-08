class_name EnergyChange
extends RefCounted

var value: float
var maximum: float


func _init(now: float, most: float) -> void:
	value = now
	maximum = most
