class_name BotIntentSource
extends IRunBoundSource
## Drives a course by itself, for tests: towards the next point, thrust always held. It reads
## where the raft is and nothing of the rules. Unbound it does nothing.

## How near a point must be before the bot aims for the one after it.
const REACHED := 10.0
const STEER_GAIN := 2.0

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
	while next < _path.size() - 1 and pose.position.distance_to(_path[next]) < REACHED:
		next += 1
	var to := _path[next] - pose.position
	var ahead := pose.forward()
	var right := Vector3(-ahead.z, 0.0, ahead.x)
	return RaftIntent.new(clampf(atan2(to.dot(right), to.dot(ahead)) * STEER_GAIN, -1.0, 1.0), true)


func reset() -> void:
	pass  # it holds no input
