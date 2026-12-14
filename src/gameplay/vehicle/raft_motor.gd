class_name RaftMotor
extends RigidBody3D
## Turns gated intent into forces. Steer moves the rider round the tube; thrust pushes the raft
## directly away from the rider. The raft itself never turns.
## The run ticker calls apply once per tick, before the physics
## step. The raft cannot sink, climb or flip: height, pitch and roll are locked (Phase 8 owns
## the real water model). Until construct is called it does nothing.

## Used when no level gives its own; leaving the bounds is a fault, not a place to be.
const BOUNDS := AABB(Vector3(-20, -2, -200), Vector3(40, 4, 230))

## How fast the rider goes round the tube at full steer, in radians a second.
const RIDER_SPEED := 4.8
## The share of the speed into a wall or a solid obstacle that comes back out of it.
const BOUNCE := 0.6
## Slower hits than this, in metres a second, are only touches.
const BOUNCE_SPEED := 1.5
## Hits at least this hard set the raft turning.
const SPIN_SPEED := 3.0
## Radians a second of turn for each metre a second carried along what was hit.
const SPIN_PER_SPEED := 0.45
const MIN_SPIN := 1.2
const MAX_SPIN := 3.5
## How quickly a turn dies away: the share lost each second is about this.
const SPIN_DRAG := 1.2

## Where the rider is round the tube: 0 is the back, a quarter turn is the right side.
var rider_angle := 0.0
## Whether thrust was applied this tick. Effects read this, not the touch.
var granted_thrust := false
## How fast the raft is turning after a hit, radians a second, and how far it has turned. The body
## never turns: the tube is drawn turned and the rider is carried round with it.
var spin := 0.0
var spin_angle := 0.0

var _definition: RaftDefinition
var _start: RaftPose
var _log: ILog
var _contacts: IContactSink
var _bounds := BOUNDS
## What the velocity was going into the physics step, so a hit can be measured after it.
var _before := Vector3.ZERO


func construct(definition: RaftDefinition, start: RaftPose, log: ILog,
		contacts: IContactSink = null, bounds: AABB = BOUNDS) -> void:
	_definition = definition
	_start = start
	_log = log
	_contacts = contacts
	_bounds = bounds
	mass = definition.mass
	gravity_scale = 0.0
	axis_lock_linear_y = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.0
	can_sleep = false
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	teleport(start)


func is_constructed() -> bool:
	return _definition != null


func apply(gated: RaftIntent) -> void:
	if _definition == null:
		return
	if not (global_position.is_finite() and linear_velocity.is_finite() and _bounds.has_point(global_position)):
		# made safe at once; what leaving the world costs is the referee's business
		_log.failure(ILog.Category.PHYSICS, "raft", "left the world, returned to the start")
		teleport(_start)
		if _contacts != null:
			_contacts.report(ContactReport.new(ContactKind.Value.OUT_OF_BOUNDS))
		return
	# a push from anywhere else is held to the cap too
	linear_velocity = linear_velocity.limit_length(_definition.max_speed)
	var step := get_physics_process_delta_time()
	spin_angle = wrapf(spin_angle + spin * step, -PI, PI)
	rider_angle = wrapf(rider_angle + spin * step, -PI, PI)
	spin *= exp(-SPIN_DRAG * step)
	rider_angle = wrapf(rider_angle + gated.steer * RIDER_SPEED * step, -PI, PI)
	# the same in every direction, since the raft is pushed every way
	var force := -linear_velocity * (_definition.drag if gated.thrust else _definition.coast_drag)
	granted_thrust = gated.thrust
	if granted_thrust:
		force += push_direction() * _definition.thrust_force
	# trimmed so that this step cannot carry the raft past the cap
	var next := linear_velocity + force / mass * step
	if next.length() > _definition.max_speed:
		force = (next.limit_length(_definition.max_speed) - linear_velocity) * mass / step
	apply_central_force(force)
	_before = linear_velocity + force / mass * step


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	for index in state.get_contact_count():
		var out := state.get_contact_local_normal(index)  # in world terms, towards the raft
		out.y = 0.0
		if out.length_squared() > 0.01:
			state.linear_velocity = bounce(out.normalized(), state.linear_velocity)


## Reflects a hit off a surface facing out, and returns the velocity to leave with.
func bounce(out: Vector3, velocity: Vector3) -> Vector3:
	var into := -_before.dot(out)
	if into < BOUNCE_SPEED:
		return velocity
	if into >= SPIN_SPEED:
		# the side that touches is dragged back, which turns the raft
		var turn := out.cross(_before + out * into).y * SPIN_PER_SPEED
		var way := -1.0 if turn < 0.0 else 1.0
		spin = way * clampf(absf(turn), MIN_SPIN, MAX_SPIN)
	_before = velocity + out * (into * BOUNCE - velocity.dot(out))  # counted once
	return _before


func pose() -> RaftPose:
	return RaftPose.new(global_position, global_rotation.y, linear_velocity, rider_angle)


## Away from the rider, flat on the water.
func push_direction() -> Vector3:
	return -(global_transform.basis * Vector3(sin(rider_angle), 0.0, cos(rider_angle))).normalized()


func speed() -> float:
	return linear_velocity.length()


func apply_burst() -> void:
	if _definition == null:
		return
	linear_velocity = (linear_velocity + push_direction() * (_definition.max_speed * 0.5)).limit_length(_definition.max_speed)


## Back to where it was constructed.
func respawn() -> void:
	teleport(_start)


## Places the raft and stops it. For the start and for recovery, never for ordinary movement.
func teleport(to: RaftPose) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, to.yaw), to.position)
	linear_velocity = to.velocity
	angular_velocity = Vector3.ZERO
	granted_thrust = false
	rider_angle = to.rider_angle
	spin = 0.0
	spin_angle = 0.0
	_before = to.velocity
	reset_physics_interpolation()
