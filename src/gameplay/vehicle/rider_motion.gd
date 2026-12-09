class_name RiderMotion
extends Node3D
## Makes the rider lively: leans into a turn, tips forward when pushing, settles when still.
## Looks only. It has no collider and writes nothing to the raft, so no rule or physics result
## can depend on it (like RaftBob).

@export var turn_lean_degrees := 14.0
@export var thrust_tilt_degrees := 12.0
@export var thrust_stretch := 0.06
@export var follow_speed := 8.0

var _lean := 0.0
var _tilt := 0.0
var _stretch := 0.0


func _ready() -> void:
	# moved every frame under the raft's interpolated pose, so it adds none of its own
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	var motor := _motor()
	var turning := 0.0
	var pushing := 0.0
	if motor != null:
		turning = clampf(motor.angular_velocity.y / 1.5, -1.0, 1.0)
		pushing = 1.0 if motor.granted_thrust else 0.0
	var blend := 1.0 - exp(-follow_speed * delta)
	_lean = lerpf(_lean, turning, blend)
	_tilt = lerpf(_tilt, pushing, blend)
	_stretch = lerpf(_stretch, pushing, blend)
	rotation.z = deg_to_rad(_lean * turn_lean_degrees)
	rotation.x = deg_to_rad(-_tilt * thrust_tilt_degrees)
	scale = Vector3(1.0 - _stretch * thrust_stretch * 0.5, 1.0 + _stretch * thrust_stretch, 1.0 - _stretch * thrust_stretch * 0.5)


## The raft this rider stands on: the visual node's parent. Null in a preview.
func _motor() -> RaftMotor:
	var visual := get_parent()
	return visual.get_parent() as RaftMotor if visual != null else null
