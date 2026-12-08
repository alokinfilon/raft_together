@tool
class_name SpawnerComponent
extends Node3D
## Puts pooled things into the level on a schedule of run time, and takes them back when their
## time is up. The run ticker drives it, so a pause holds the schedule.

## A prefab whose root is a ContactZone or a LinearMoverComponent carrying one.
@export var actor: PackedScene
## How many may be alive at once; the pool is made this big.
@export var max_live := 1
@export var overflow := ActorPool.Overflow.REFUSE_AND_LOG
@export var first_after_seconds := 1.0
@export var every_seconds := 5.0
@export var lifetime_seconds := 7.0
## Each one starts up to this far before or behind the spawner, along its Z.
@export var spread := 0.0
## Clear everything when the raft is put back at a checkpoint.
@export var reset_on_respawn := false


## One thing the spawner has out.
class Spawned extends RefCounted:
	var handle: PoolHandle
	var born: float


## What the run ticker poses.
class Driver extends IRunMover:
	var _target: SpawnerComponent

	func _init(target: SpawnerComponent) -> void:
		_target = target

	func pose(run_time: float) -> void:
		_target.tick(run_time)


## Run time is a count of ticks times their length; this absorbs the rounding.
const SLACK := 0.001

var _pool: ActorPool
var _register: Callable
var _dice := RandomNumberGenerator.new()
var _out: Array[Spawned] = []
var _next := 0.0


## register is given each zone before it enters the tree, and returns its new id.
func construct(pool: ActorPool, register: Callable, dice_seed: int) -> IRunMover:
	_pool = pool
	_register = register
	_dice.seed = dice_seed
	_next = first_after_seconds
	_out.clear()
	return Driver.new(self)


func tick(run_time: float) -> void:
	var index := _out.size() - 1
	while index >= 0:
		var one := _out[index]
		if _pool.is_live(one.handle) and run_time - one.born + SLACK >= lifetime_seconds:
			_pool.give_back(one.handle)
		if not _pool.is_live(one.handle):
			_out.remove_at(index)
		index -= 1
	if run_time + SLACK >= _next:
		# the next time is counted from the schedule, so there is never a burst to catch up
		_next += every_seconds
		_spawn(run_time)
	for one in _out:
		var mover := _pool.node(one.handle) as LinearMoverComponent
		if mover != null:
			mover.pose_at(run_time - one.born)


func return_all() -> void:
	if _pool != null:
		_pool.return_all()
	_out.clear()


## The things out now, oldest first.
func spawned() -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for one in _out:
		if _pool.is_live(one.handle):
			nodes.append(_pool.node(one.handle))
	return nodes


func _spawn(run_time: float) -> void:
	var handle := _pool.rent()
	if handle == null:
		return
	var node := _pool.node(handle)
	node.position = Vector3(0.0, 0.0, _dice.randf_range(-spread, spread))
	# an id and a sink before it can be touched
	_register.call(_pool.zone(handle))
	add_child(node)
	var mover := node as LinearMoverComponent
	if mover != null:
		mover.construct()
	node.reset_physics_interpolation()  # not smoothed from where its last life ended
	var one := Spawned.new()
	one.handle = handle
	one.born = run_time
	_out.append(one)
