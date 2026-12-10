extends Node3D
## Turns what it holds round and round about its upright axis. Looks only.

## Radians a second.
@export var speed := 3.0


func _process(delta: float) -> void:
	rotate_y(speed * delta)
