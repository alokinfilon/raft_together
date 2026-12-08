class_name RaftPose
extends RefCounted
## Where the raft is, which way it points and how it is moving. A copy, not a live view.

var position: Vector3
## Radians about the up axis. 0 points down the course, towards -Z.
var yaw: float
var velocity: Vector3


func _init(at: Vector3 = Vector3.ZERO, heading: float = 0.0, moving: Vector3 = Vector3.ZERO) -> void:
	position = at
	yaw = heading
	velocity = moving


func forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, yaw)
