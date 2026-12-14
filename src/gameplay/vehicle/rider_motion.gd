class_name RiderMotion
extends Node3D
## Draws the rider in the water round the outside of the swim tube, facing it, where the motor says
## it is. It holds still unless the player moves it. Looks only: no collider, nothing written to
## the raft.

## Where the rider swims: against the tube, hands resting on it. The water surface is the raft's own height 0,
## so a negative height puts the lower half of the rider under it.
@export var ring_radius := 2.05
@export var ring_height := -0.5
@export var follow_speed := 20.0

## The angle drawn: it trails the motor's a little, to smooth the physics ticks.
var angle := 0.0


func _ready() -> void:
	# moved every frame under the raft's interpolated pose, so it adds none of its own
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	var motor := _motor()
	step(delta, motor.rider_angle if motor != null else 0.0)


## One frame: move towards where the rider is.
func step(delta: float, wanted: float) -> void:
	angle = lerp_angle(angle, wanted, 1.0 - exp(-follow_speed * delta))
	position = Vector3(ring_radius * sin(angle), ring_height, ring_radius * cos(angle))
	rotation = Vector3(0.0, angle, 0.0)


## The raft this rider stands on: the visual node's parent. Null in a preview.
func _motor() -> RaftMotor:
	var visual := get_parent()
	return visual.get_parent() as RaftMotor if visual != null else null
