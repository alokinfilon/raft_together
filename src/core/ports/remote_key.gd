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


func allows(value: float) -> bool:
	return is_finite(value) and value >= minimum and value <= maximum


## Seconds a level may take to load before it counts as failed. The one key so far.
static func level_load_deadline(shipped: float) -> RemoteKey:
	return RemoteKey.new("load.level.deadline_seconds", shipped, 5.0, 30.0)
