class_name BotIntentSource
extends IRunBoundSource
## Drives a course by itself, for tests: moves the rider to the side away from the next
## point, then thrusts. It reads
## where the raft is and nothing of the rules. Unbound it does nothing.

## How near a point must be before the bot aims for the one after it.
const REACHED := 10.0
## Farther than this from the point it wants, the raft has been sent back, and the bot goes back
## to the points near it rather than cut across the bends.
const LOST := 30.0
const STEER_GAIN := 4.0
## It pushes only when the rider is within this of the wanted side.
const AIM := 1.0
## How much of the current speed it takes off the direction it wants, to stop sliding wide.
const DAMPING := 0.3

## The point being steered for.
var next := 1

var _path := PackedVector3Array()
var _pose := Callable()


func bind(path: PackedVector3Array, pose: Callable) -> void:
	_path = path
	_pose = pose
	next = 1


func unbind() -> void:
	_path = PackedVector3Array()
	_pose = Callable()


func sample(_tick: int) -> RaftIntent:
	if _path.size() < 2 or not _pose.is_valid():
		return RaftIntent.new()
	var pose: RaftPose = _pose.call()
	if pose.position.distance_to(_path[next]) > LOST:
		next = _nearest(pose.position)
	while next < _path.size() - 1 and pose.position.distance_to(_path[next]) < REACHED:
		next += 1
	var aim := (_path[next] - pose.position).normalized()
	var sliding := pose.velocity - aim * pose.velocity.dot(aim)
	var to := aim - sliding * DAMPING
	var ahead := pose.forward()
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	# the rider goes opposite to where the raft should go
	var wanted := atan2(-to.dot(right), to.dot(ahead))
	var error := wrapf(wanted - pose.rider_angle, -PI, PI)
	return RaftIntent.new(clampf(error * STEER_GAIN, -1.0, 1.0), absf(error) < AIM)


func _nearest(at: Vector3) -> int:
	var best := 1
	for index in range(2, _path.size()):
		if at.distance_to(_path[index]) < at.distance_to(_path[best]):
			best = index
	return best


func reset() -> void:
	pass  # it holds no input
