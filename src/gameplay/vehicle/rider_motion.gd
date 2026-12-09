class_name RiderMotion
extends Node3D
## The rider swims in the water round the outside of the swim tube, lower half under the surface,
## head and shoulders above it: it kicks to the back when the raft is pushed, swims to the side
## it turns toward, and drifts round the tube when nothing is happening. Looks only: no collider, nothing written to the raft, so no rule or physics
## result can depend on it (like RaftBob).

## Where the rider swims: just outside the tube. The water surface is the raft's own height 0,
## so a negative height puts the lower half of the rider under it.
@export var ring_radius := 2.05
@export var ring_height := -0.65
@export var walk_speed := 2.6
@export var stroll_speed := 0.45
@export var bob_height := 0.07
@export var waddle_degrees := 8.0
@export var swim_lean_degrees := 14.0
@export var thrust_tilt_degrees := 12.0
@export var turn_threshold := 0.25
@export var follow_speed := 8.0

## Position round the tube in radians: 0 is the back, a quarter turn is the right side.
var angle := 0.0
var _phase := 0.0
var _yaw := 0.0
var _tilt := 0.0
var _walking := false


func _ready() -> void:
	# moved every frame under the raft's interpolated pose, so it adds none of its own
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	var motor := _motor()
	var turning := 0.0
	var pushing := false
	if motor != null:
		turning = clampf(motor.angular_velocity.y / 1.5, -1.0, 1.0)
		pushing = motor.granted_thrust
	step(delta, turning, pushing)


## One frame of the rider's behaviour. turning is -1 to 1, positive to the left.
func step(delta: float, turning: float, pushing: bool) -> void:
	var wanted := angle
	var strolling := false
	if pushing:
		wanted = 0.0
	elif absf(turning) > turn_threshold:
		wanted = -signf(turning) * PI * 0.5
	else:
		wanted = angle + stroll_speed * delta * 8.0
		strolling = true
	var gap := wrapf(wanted - angle, -PI, PI)
	var reach := (stroll_speed if strolling else walk_speed) * delta
	var moved := clampf(gap, -reach, reach)
	angle = wrapf(angle + moved, -PI, PI)
	_walking = absf(moved) > 0.0005
	_phase += delta * (9.0 if _walking else 2.0)
	var blend := 1.0 - exp(-follow_speed * delta)
	# facing: along the way it walks, otherwise forward
	var facing := 0.0
	if _walking:
		var way := signf(moved)
		facing = atan2(-way * cos(angle), way * sin(angle))
	_yaw = lerp_angle(_yaw, facing, blend)
	var lean := (swim_lean_degrees if _walking else 0.0) + (thrust_tilt_degrees if pushing else 0.0)
	_tilt = lerpf(_tilt, lean, blend)
	var bob := absf(sin(_phase)) * bob_height if _walking else sin(_phase) * bob_height * 0.15
	position = Vector3(ring_radius * sin(angle), ring_height + bob, ring_radius * cos(angle))
	rotation = Vector3(deg_to_rad(-_tilt), _yaw,
		deg_to_rad(sin(_phase) * waddle_degrees if _walking else 0.0))


## The raft this rider stands on: the visual node's parent. Null in a preview.
func _motor() -> RaftMotor:
	var visual := get_parent()
	return visual.get_parent() as RaftMotor if visual != null else null
