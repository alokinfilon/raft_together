class_name RaftMotor
extends RigidBody3D
## Turns gated intent into forces. The run ticker calls apply once per tick, before the physics
## step. The raft cannot sink, climb or flip: height, pitch and roll are locked (Phase 8 owns
## the real water model). Until construct is called it does nothing.

## Used when no level gives its own; leaving the bounds is a fault, not a place to be.
const BOUNDS := AABB(Vector3(-20, -2, -200), Vector3(40, 4, 230))

## Whether thrust was applied this tick. Effects read this, not the touch.
var granted_thrust := false

var _definition: RaftDefinition
var _start: RaftPose
var _log: ILog
var _contacts: IContactSink
var _bounds := BOUNDS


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
	axis_lock_angular_z = true
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.0
	can_sleep = false
	continuous_cd = true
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
	var ahead := -global_transform.basis.z
	var along := ahead * linear_velocity.dot(ahead)
	var across := linear_velocity - along
	var force := -(along * _definition.drag + across * _definition.lateral_drag)
	granted_thrust = gated.thrust
	if granted_thrust:
		force += ahead * _definition.thrust_force
	# trimmed so that this step cannot carry the raft past the cap
	var step := get_physics_process_delta_time()
	var next := linear_velocity + force / mass * step
	if next.length() > _definition.max_speed:
		force = (next.limit_length(_definition.max_speed) - linear_velocity) * mass / step
	apply_central_force(force)
	apply_torque(Vector3.UP * (-gated.steer * _definition.steering_torque
		- angular_velocity.y * _definition.angular_drag))


func pose() -> RaftPose:
	return RaftPose.new(global_position, global_rotation.y, linear_velocity)


func speed() -> float:
	return linear_velocity.length()


func apply_burst() -> void:
	if _definition == null:
		return
	var ahead := -global_transform.basis.z
	linear_velocity = (linear_velocity + ahead * (_definition.max_speed * 0.5)).limit_length(_definition.max_speed)


## Back to where it was constructed.
func respawn() -> void:
	teleport(_start)


## Places the raft and stops it. For the start and for recovery, never for ordinary movement.
func teleport(to: RaftPose) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, to.yaw), to.position)
	linear_velocity = to.velocity
	angular_velocity = Vector3.ZERO
	granted_thrust = false
	reset_physics_interpolation()
