class_name FollowCamera
extends Camera3D
## Sits behind the raft and follows it smoothly. It only reads. Framing and shake are Phase 21's.

@export var distance := 9.0
@export var height := 4.5
## How far ahead of the raft it looks, so the way forward is visible.
@export var look_ahead := 4.0
## Higher follows more tightly.
@export var tightness := 5.0

var _target: Node3D
var _yaw := 0.0
var _focus := Vector3.ZERO


func _ready() -> void:
	# moved every frame from the interpolated target, so the engine must not interpolate it too
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func bind(target: Node3D) -> void:
	_target = target
	_yaw = target.global_rotation.y
	_focus = target.global_position
	_place()


func unbind() -> void:
	_target = null


func is_bound() -> bool:
	return is_instance_valid(_target)


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var seen := _target.get_global_transform_interpolated()
	var weight := 1.0 - exp(-tightness * delta)
	_yaw = lerp_angle(_yaw, seen.basis.get_euler().y, weight)
	_focus = _focus.lerp(seen.origin, weight)
	_place()


func _place() -> void:
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var eye := _focus - ahead * distance + Vector3.UP * height
	look_at_from_position(eye, _focus + ahead * look_ahead)
