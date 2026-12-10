class_name RaftPose
extends RefCounted
## Where the raft is, which way it points and how it is moving. A copy, not a live view.

var position: Vector3
## Radians about the up axis. 0 points down the course, towards -Z.
var yaw: float
var velocity: Vector3
## Where the rider is round the tube.
var rider_angle: float


func _init(at: Vector3 = Vector3.ZERO, heading: float = 0.0, moving: Vector3 = Vector3.ZERO,
		rider: float = 0.0) -> void:
	position = at
	yaw = heading
	velocity = moving
	rider_angle = rider


func forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, yaw)
