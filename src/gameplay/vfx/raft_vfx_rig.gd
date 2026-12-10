class_name RaftVfxRig
extends Node3D
## Continuous thrust puff and water wake particles following the interpolated raft.

const WAKE_SPEED_THRESHOLD := 1.5
const HIT_FLASH_SECONDS := 0.25

var _motor: RaftMotor
var _thrust_particles: CPUParticles3D
var _wake_particles: CPUParticles3D
var _flash_left := 0.0
var _gone_left := 0.0
var _visual: Node3D


func construct(motor: RaftMotor) -> void:
	_motor = motor
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _motor != null:
		_visual = _motor.get_node_or_null("Visual") as Node3D

	var puff_mat := StandardMaterial3D.new()
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.vertex_color_use_as_albedo = true
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.22
	puff_mesh.height = 0.44
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 3
	puff_mesh.material = puff_mat

	_thrust_particles = CPUParticles3D.new()
	_thrust_particles.amount = 14
	_thrust_particles.lifetime = 0.45
	_thrust_particles.direction = Vector3(0.0, 0.2, 1.0)
	_thrust_particles.spread = 28.0
	_thrust_particles.initial_velocity_min = 3.5
	_thrust_particles.initial_velocity_max = 6.0
	_thrust_particles.gravity = Vector3(0.0, 1.8, 0.0)
	_thrust_particles.color = Color(0.55, 0.95, 0.35, 0.85)
	_thrust_particles.mesh = puff_mesh
	_thrust_particles.position = Vector3(0.0, 0.35, 1.9)
	_thrust_particles.emitting = false
	add_child(_thrust_particles)

	_wake_particles = CPUParticles3D.new()
	_wake_particles.amount = 16
	_wake_particles.lifetime = 0.55
	_wake_particles.direction = Vector3(0.0, 0.15, 1.0)
	_wake_particles.spread = 45.0
	_wake_particles.initial_velocity_min = 1.5
	_wake_particles.initial_velocity_max = 3.0
	_wake_particles.gravity = Vector3(0.0, -2.0, 0.0)
	_wake_particles.color = Color(0.85, 0.95, 1.0, 0.7)
	_wake_particles.mesh = puff_mesh
	_wake_particles.position = Vector3(0.0, 0.05, 1.6)
	_wake_particles.emitting = false
	add_child(_wake_particles)


func flash_hit() -> void:
	_flash_left = HIT_FLASH_SECONDS


## The raft is not there to be seen for this long.
func vanish(seconds: float) -> void:
	_gone_left = seconds
	if _visual != null:
		_visual.visible = false


func step(delta: float, active: bool) -> void:
	if _gone_left > 0.0:
		_gone_left -= delta
		if _gone_left <= 0.0 and _visual != null and is_instance_valid(_visual):
			_visual.visible = true
	if _motor == null or not is_instance_valid(_motor):
		_thrust_particles.emitting = false
		_wake_particles.emitting = false
		return
	global_transform = _motor.get_global_transform_interpolated()
	# the puff comes out behind the rider, on whichever side that is
	var side := Vector3(sin(_motor.rider_angle), 0.0, cos(_motor.rider_angle))
	_thrust_particles.position = side * 2.1 + Vector3.UP * 0.35
	_thrust_particles.direction = side + Vector3.UP * 0.2
	_thrust_particles.emitting = active and _motor.granted_thrust and _gone_left <= 0.0
	var travel := global_basis.inverse() * Vector3(_motor.linear_velocity.x, 0.0, _motor.linear_velocity.z)
	if travel.length() > WAKE_SPEED_THRESHOLD:
		var behind := -travel.normalized()
		_wake_particles.position = behind * 1.6 + Vector3.UP * 0.05
		_wake_particles.direction = behind + Vector3.UP * 0.15
	_wake_particles.emitting = _motor.linear_velocity.length() > WAKE_SPEED_THRESHOLD
	if _flash_left > 0.0:
		_flash_left = maxf(0.0, _flash_left - delta)
		if _visual != null:
			var pulse := 1.0 + 0.12 * sin((_flash_left / HIT_FLASH_SECONDS) * PI * 4.0)
			_visual.scale = Vector3(pulse, 1.0 / pulse, pulse)
			if _flash_left <= 0.0:
				_visual.scale = Vector3.ONE
