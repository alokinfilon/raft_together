class_name FollowCamera
extends Camera3D
## Sits behind the raft and follows it smoothly with speed framing and impact shake.

@export var distance := 9.0
@export var height := 4.5
## How far ahead of the raft it looks, so the way forward is visible.
@export var look_ahead := 4.0
## Higher follows more tightly.
@export var tightness := 5.0
@export var speed_pullback := 1.5
@export var look_ahead_boost := 1.5
@export var fov_boost := 7.0
@export var max_speed_hint := 12.0

var _target: Node3D
var _yaw := 0.0
var _focus := Vector3.ZERO
var _base_fov := 0.0
var _speed_ratio := 0.0
var _shake_time := 0.0
var _shake_duration := 0.0
var _shake_strength := 0.0
var _shake_phase := 0.0


func _ready() -> void:
	# moved every frame from the interpolated target, so the engine must not interpolate it too
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_base_fov = fov


func bind(target: Node3D) -> void:
	if _base_fov <= 0.0:
		_base_fov = fov
	_target = target
	_yaw = target.global_rotation.y
	_focus = target.global_position
	_speed_ratio = 0.0
	_shake_time = 0.0
	_shake_strength = 0.0
	fov = _base_fov
	_place()


func unbind() -> void:
	_target = null
	_speed_ratio = 0.0
	_shake_time = 0.0
	_shake_strength = 0.0
	if _base_fov > 0.0:
		fov = _base_fov


func is_bound() -> bool:
	return is_instance_valid(_target)


func add_shake(strength := 0.45, duration := 0.35) -> void:
	if strength <= 0.0 or duration <= 0.0:
		return
	_shake_strength = minf(1.0, maxf(_shake_strength, strength))
	_shake_duration = maxf(_shake_duration, duration)
	_shake_time = _shake_duration


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var seen := _target.get_global_transform_interpolated()
	var weight := 1.0 - exp(-tightness * delta)
	_yaw = lerp_angle(_yaw, seen.basis.get_euler().y, weight)
	_focus = _focus.lerp(seen.origin, weight)
	var target_ratio := 0.0
	if _target is RigidBody3D and max_speed_hint > 0.0:
		target_ratio = clampf((_target as RigidBody3D).linear_velocity.length() / max_speed_hint, 0.0, 1.0)
	_speed_ratio = lerpf(_speed_ratio, target_ratio, weight)
	if _base_fov > 0.0:
		fov = _base_fov + fov_boost * _speed_ratio
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		_shake_phase += delta * 42.0
		if _shake_time <= 0.0:
			_shake_strength = 0.0
			_shake_duration = 0.0
	_place()


func _place() -> void:
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, _yaw)
	var d := distance + speed_pullback * _speed_ratio
	var ahead_dist := look_ahead + look_ahead_boost * _speed_ratio
	var eye := _focus - ahead * d + Vector3.UP * height
	var target := _focus + ahead * ahead_dist
	if _shake_time > 0.0 and _shake_duration > 0.0:
		var decay := _shake_time / _shake_duration
		var amp := _shake_strength * decay * decay
		var offset := right * (sin(_shake_phase) * amp) + Vector3.UP * (cos(_shake_phase * 1.37) * amp * 0.6)
		eye += offset
		target += offset * 0.5
	look_at_from_position(eye, target)
