class_name RaftIntent
extends RefCounted
## What a driver wants this tick, whoever the driver is. Not changed after it is made.
## An action fired when action_serial differs from the last one seen; it wraps at 256.

## -1 is hard left, 1 is hard right.
var steer: float
## Held, or pressed at any time since the last sample.
var thrust: bool
var action_serial: int


func _init(steer_value: float = 0.0, thrust_value: bool = false, serial: int = 0) -> void:
	steer = steer_value
	thrust = thrust_value
	action_serial = serial
