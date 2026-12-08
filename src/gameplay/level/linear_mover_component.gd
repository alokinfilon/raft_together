@tool
class_name LinearMoverComponent
extends Node3D
## Carries its children to and fro between where it is placed and that place plus travel.
## The position depends on run time alone, so a pause holds it and a retry repeats it.

@export var travel := Vector3(8, 0, 0)
## There and back.
@export var period_seconds := 4.0
## Where in the period it starts, 0 to 1.
@export var phase := 0.0
## The zone it moves, needed when a spawner pools it.
@export var carries: ContactZone

var _origin := Vector3.ZERO


## What the run ticker poses.
class Driver extends IRunMover:
	var _target: LinearMoverComponent

	func _init(target: LinearMoverComponent) -> void:
		_target = target

	func pose(run_time: float) -> void:
		_target.pose_at(run_time)


func construct() -> IRunMover:
	_origin = position
	pose_at(0.0)
	reset_physics_interpolation()
	return Driver.new(self)


func pose_at(run_time: float) -> void:
	var turn := fposmod(run_time / period_seconds + phase, 1.0)
	position = _origin + travel * (1.0 - absf(2.0 * turn - 1.0))


## Metres a second.
func speed() -> float:
	return 2.0 * travel.length() / period_seconds if period_seconds > 0.0 else 0.0
