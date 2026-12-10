class_name VfxBurst
extends Node3D
## Pooled one-shot 3D particle burst for hits, pickups, checkpoints, and finish.

enum Kind { THRUST_PUFF, HAZARD_SPLASH, PICKUP_SPARKLE, CHECKPOINT_RING, FINISH_CONFETTI,
	BLAST, BLAST_SMOKE }

var _particles: CPUParticles3D
var _material: StandardMaterial3D
var _time_left := 0.0


func _init() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true

	var mesh := SphereMesh.new()
	mesh.radius = 0.18
	mesh.height = 0.36
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = _material

	_particles = CPUParticles3D.new()
	_particles.one_shot = true
	_particles.explosiveness = 0.9
	_particles.mesh = mesh
	_particles.emitting = false
	add_child(_particles)
	visible = false


func play(kind: Kind, at: Vector3, direction := Vector3.BACK) -> void:
	global_position = at
	visible = true
	var dir := direction.normalized() if direction.length_squared() > 0.001 else Vector3.UP
	_particles.scale_amount_min = 1.0
	_particles.scale_amount_max = 1.0
	match kind:
		Kind.THRUST_PUFF:
			_configure(10, 0.45, dir, 35.0, 3.0, 5.5, Vector3(0.0, 1.5, 0.0), Color(0.55, 0.95, 0.35, 0.9))
		Kind.HAZARD_SPLASH:
			_configure(16, 0.55, Vector3.UP, 65.0, 4.5, 8.0, Vector3(0.0, -14.0, 0.0), Color(1.0, 0.45, 0.2, 0.95))
		Kind.PICKUP_SPARKLE:
			_configure(14, 0.50, Vector3.UP, 55.0, 3.5, 6.5, Vector3(0.0, -4.0, 0.0), Color(0.35, 1.0, 0.55, 0.95))
		Kind.CHECKPOINT_RING:
			_configure(18, 0.65, Vector3.UP, 75.0, 4.0, 7.5, Vector3(0.0, -5.0, 0.0), Color(0.4, 0.9, 1.0, 0.95))
		Kind.FINISH_CONFETTI:
			_configure(28, 1.10, Vector3.UP, 80.0, 6.0, 11.0, Vector3(0.0, -9.8, 0.0), Color(1.0, 0.85, 0.25, 1.0))
		Kind.BLAST:
			_configure(90, 0.7, Vector3.UP, 130.0, 6.0, 15.0, Vector3(0.0, -10.0, 0.0), Color(1.0, 0.62, 0.08, 1.0))
			_particles.scale_amount_min = 0.7
			_particles.scale_amount_max = 2.0
		Kind.BLAST_SMOKE:
			_configure(24, 1.0, Vector3.UP, 90.0, 1.5, 5.0, Vector3(0.0, 1.5, 0.0), Color(0.3, 0.28, 0.28, 0.9))
			_particles.scale_amount_min = 1.5
			_particles.scale_amount_max = 3.2
	_particles.restart()
	_particles.emitting = true


func step(delta: float) -> bool:
	_time_left -= delta
	return _time_left <= 0.0


func reset_for_reuse() -> void:
	_time_left = 0.0
	_particles.emitting = false
	visible = false


func _configure(amount: int, lifetime: float, dir: Vector3, spread: float,
		vel_min: float, vel_max: float, gravity: Vector3, color: Color) -> void:
	_particles.amount = amount
	_particles.lifetime = lifetime
	_particles.direction = dir
	_particles.spread = spread
	_particles.initial_velocity_min = vel_min
	_particles.initial_velocity_max = vel_max
	_particles.gravity = gravity
	_particles.color = color
	_time_left = lifetime + 0.05
