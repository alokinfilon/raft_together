class_name PlaceholderBob
extends IRunMover
## Rocks the placeholder raft, so a frozen run is visible. Removed in Phase 6.

var _target: Node3D
var _height: float


func _init(target: Node3D) -> void:
	_target = target
	_height = target.position.y


func pose(run_time: float) -> void:
	if not is_instance_valid(_target):
		return
	_target.position.y = _height + sin(run_time * 2.0) * 0.12
	_target.rotation.z = sin(run_time * 1.3) * 0.05
