class_name RaftVfxRig
extends Node3D
## Continuous thrust puff and water wake particles following the interpolated raft.

const WAKE_SPEED_THRESHOLD := 1.5
const HIT_FLASH_SECONDS := 0.25
## Rings that spread on the water, left where they were made.
const RIPPLES := 12
## Just clear of the water, so the two do not flicker.
const RIPPLE_HEIGHT := 0.08
## Where the rider swims, from the raft's middle.
const RIDER_OUT := 2.05

var _motor: RaftMotor
var _thrust_particles: CPUParticles3D
var _wake_particles: CPUParticles3D
var _flash_left := 0.0
var _gone_left := 0.0
var _visual: Node3D
var _ripples: Array[MeshInstance3D] = []
var _ripple_age := PackedFloat32Array()
## x the seconds it lasts, y and z its first and last radius, w how solid it starts.
var _ripple_plan: Array[Vector4] = []
var _next_ripple := 0
var _raft_wait := 0.0
var _rider_wait := 0.0
var _rider_was := 0.0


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
	_thrust_particles.position = Vector3(0.0, 0.35, 2.2)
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
	_wake_particles.position = Vector3(0.0, 0.05, 1.85)
	_wake_particles.emitting = false
	add_child(_wake_particles)
	_build_ripples()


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
	_ripple(delta)
	# the puff comes out behind the rider, on whichever side that is
	var side := Vector3(sin(_motor.rider_angle), 0.0, cos(_motor.rider_angle))
	_thrust_particles.position = side * 2.4 + Vector3.UP * 0.35
	_thrust_particles.direction = side + Vector3.UP * 0.2
	_thrust_particles.emitting = active and _motor.granted_thrust and _gone_left <= 0.0
	var travel := global_basis.inverse() * Vector3(_motor.linear_velocity.x, 0.0, _motor.linear_velocity.z)
	if travel.length() > WAKE_SPEED_THRESHOLD:
		var behind := -travel.normalized()
		_wake_particles.position = behind * 1.85 + Vector3.UP * 0.05
		_wake_particles.direction = behind + Vector3.UP * 0.15
	_wake_particles.emitting = _motor.linear_velocity.length() > WAKE_SPEED_THRESHOLD
	if _flash_left > 0.0:
		_flash_left = maxf(0.0, _flash_left - delta)
		if _visual != null:
			var pulse := 1.0 + 0.12 * sin((_flash_left / HIT_FLASH_SECONDS) * PI * 4.0)
			_visual.scale = Vector3(pulse, 1.0 / pulse, pulse)
			if _flash_left <= 0.0:
				_visual.scale = Vector3.ONE


## A soft white ring of radius one: clear inside and out, solid between.
func _ring_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii: Array[float] = [0.72, 0.9, 1.0]
	var solid: Array[float] = [0.0, 1.0, 0.0]
	for step_index in 24:
		for band in 2:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var turn := TAU * (step_index + corner.x) / 24.0
				var ring := band + corner.y
				tool.set_color(Color(1.0, 1.0, 1.0, solid[ring]))
				tool.add_vertex(Vector3(cos(turn), 0.0, sin(turn)) * radii[ring])
	return tool.commit()


func _build_ripples() -> void:
	var mesh := _ring_mesh()
	_ripple_age.resize(RIPPLES)
	_ripple_plan.resize(RIPPLES)
	for index in RIPPLES:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.vertex_color_use_as_albedo = true
		paint.disable_fog = true
		var ripple := MeshInstance3D.new()
		ripple.mesh = mesh
		ripple.material_override = paint
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ripple.top_level = true
		ripple.visible = false
		add_child(ripple)
		_ripples.append(ripple)


func _spread(at: Vector3, seconds: float, from: float, to: float, solid: float) -> void:
	var index := _next_ripple
	_next_ripple = (_next_ripple + 1) % RIPPLES
	_ripple_age[index] = 0.0
	_ripple_plan[index] = Vector4(seconds, from, to, solid)
	_ripples[index].global_position = Vector3(at.x, RIPPLE_HEIGHT, at.z)
	_ripples[index].scale = Vector3(from, 1.0, from)
	(_ripples[index].material_override as StandardMaterial3D).albedo_color.a = solid
	_ripples[index].visible = true


## A lazy ring now and then round a still raft, quicker and bigger ones as it moves, and small
## ones wherever the rider is paddling.
func _ripple(delta: float) -> void:
	for index in _ripples.size():
		if not _ripples[index].visible:
			continue
		_ripple_age[index] += delta
		var plan := _ripple_plan[index]
		var done := _ripple_age[index] / plan.x
		if done >= 1.0:
			_ripples[index].visible = false
			continue
		var radius := lerpf(plan.y, plan.z, 1.0 - (1.0 - done) * (1.0 - done))
		_ripples[index].scale = Vector3(radius, 1.0, radius)
		(_ripples[index].material_override as StandardMaterial3D).albedo_color.a = plan.w * (1.0 - done)
	if _gone_left > 0.0:
		return
	var speed := Vector2(_motor.linear_velocity.x, _motor.linear_velocity.z).length()
	var moving := speed > WAKE_SPEED_THRESHOLD
	_raft_wait -= delta
	if _raft_wait <= 0.0:
		_raft_wait = 0.28 if moving else 1.1
		if moving:
			_spread(global_position, 1.4, 1.9, 4.2, 0.45)
		else:
			_spread(global_position, 2.2, 2.0, 3.4, 0.3)
	var paddling := absf(angle_difference(_rider_was, _motor.rider_angle)) > 0.3 * delta
	_rider_was = _motor.rider_angle
	_rider_wait -= delta
	if _rider_wait <= 0.0:
		_rider_wait = 0.16 if paddling else 0.8
		var rider := global_transform * (Vector3(sin(_motor.rider_angle), 0.0, cos(_motor.rider_angle)) * RIDER_OUT)
		_spread(rider, 0.9, 0.35, 1.5 if paddling else 1.0, 0.6 if paddling else 0.35)

