class_name RemoteKey
extends RefCounted
## A number that could be tuned remotely, with its shipped default and safe range.

var name: String
var default_value: float
var minimum: float
var maximum: float


func _init(key: String, shipped: float, low: float, high: float) -> void:
	name = key
	default_value = shipped
	minimum = low
	maximum = high
