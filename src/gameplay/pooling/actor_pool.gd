class_name ActorPool
extends RefCounted
## Reuses the instances of one prefab for one run. Idle instances are out of the scene tree, so
## they cannot touch, move or be seen. The pool alone frees them, when the run ends.
##
## The prefab's root is a ContactZone, or a LinearMoverComponent that carries one.

enum Overflow {
	REFUSE_AND_LOG,
	RECYCLE_OLDEST,
	## For finding sizes while developing; the level validator rejects it.
	GROW_AND_LOG,
}


class Slot extends RefCounted:
	var node: Node3D
	var zone: ContactZone
	var generation := 0
	var live := false
	## Order of renting, for finding the oldest.
	var serial := 0


## Called with a zone just before it goes back.
var on_return := Callable()
## What a run did with the pool, for sizing it.
var high_water := 0
var refusals := 0
var recycles := 0
var grown := 0

var _scene: PackedScene
var _capacity: int
var _overflow: Overflow
var _label: String
var _log: ILog
var _slots: Array[Slot] = []
var _live := 0
var _rented := 0
var _disposed := false


func _init(scene: PackedScene, capacity: int, overflow: Overflow, label: String, log: ILog) -> void:
	_scene = scene
	_capacity = capacity
	_overflow = overflow
	_label = label
	_log = log


## The zone of a prefab instance, or null when it cannot be pooled.
static func zone_of(node: Node) -> ContactZone:
	if node is ContactZone:
		return node
	return (node as LinearMoverComponent).carries if node is LinearMoverComponent else null


## Makes one instance ahead of need. False when there are enough or it cannot be made.
func prewarm_one() -> bool:
	if _disposed or _slots.size() >= _capacity:
		return false
	return _add_slot() != null


## Null when refused. The caller puts node(handle) into the tree.
func rent() -> PoolHandle:
	if _disposed:
		return null
	var index := _free_slot()
	if index < 0:
		return null
	var slot := _slots[index]
	slot.live = true
	_rented += 1
	slot.serial = _rented
	_live += 1
	high_water = maxi(high_water, _live)
	return PoolHandle.new(index, slot.generation)


func is_live(handle: PoolHandle) -> bool:
	return handle != null and handle.slot < _slots.size() and _slots[handle.slot].live \
		and _slots[handle.slot].generation == handle.generation


## Null for a stale handle.
func node(handle: PoolHandle) -> Node3D:
	return _slots[handle.slot].node if is_live(handle) else null


func zone(handle: PoolHandle) -> ContactZone:
	return _slots[handle.slot].zone if is_live(handle) else null


## False, and logged, for a handle returned before.
func give_back(handle: PoolHandle) -> bool:
	if not is_live(handle):
		_log.write(ILog.Category.RUN, ILog.Level.WARNING, "Pool %s: stale or repeated return" % _label)
		return false
	_release(_slots[handle.slot])
	return true


func return_all() -> void:
	for slot in _slots:
		if slot.live:
			_release(slot)


func live_count() -> int:
	return _live


## Instances made and not yet freed.
func size() -> int:
	return _slots.size()


func dispose() -> void:
	if _disposed:
		return
	return_all()
	_disposed = true
	_log.write(ILog.Category.PERF, ILog.Level.INFO, "Pool %s: size %d, most live %d, refused %d, recycled %d, grown %d"
		% [_label, _slots.size(), high_water, refusals, recycles, grown])
	for slot in _slots:
		if is_instance_valid(slot.node):
			slot.node.free()
	_slots.clear()


func _free_slot() -> int:
	for index in _slots.size():
		if not _slots[index].live:
			return index
	if _slots.size() < _capacity:
		return _slots.size() - 1 if _add_slot() != null else -1
	match _overflow:
		Overflow.RECYCLE_OLDEST:
			var oldest := 0
			for index in _slots.size():
				if _slots[index].serial < _slots[oldest].serial:
					oldest = index
			recycles += 1
			_release(_slots[oldest])
			return oldest
		Overflow.GROW_AND_LOG:
			if _add_slot() == null:
				return -1
			grown += 1
			_log.write(ILog.Category.PERF, ILog.Level.WARNING, "Pool %s grew to %d" % [_label, _slots.size()])
			return _slots.size() - 1
	refusals += 1
	_log.write(ILog.Category.RUN, ILog.Level.WARNING, "Pool %s refused: all %d are live" % [_label, _capacity])
	return -1


func _add_slot() -> Slot:
	var made := _scene.instantiate()
	var slot := Slot.new()
	slot.node = made as Node3D
	slot.zone = zone_of(made)
	if slot.node == null or slot.zone == null:
		_log.failure(ILog.Category.CONTENT, _label, "the prefab cannot be pooled")
		made.free()
		return null
	_slots.append(slot)
	return slot


func _release(slot: Slot) -> void:
	if on_return.is_valid():
		on_return.call(slot.zone)
	slot.zone.reset_for_reuse()
	if slot.node.get_parent() != null:
		slot.node.get_parent().remove_child(slot.node)
	slot.live = false
	slot.generation += 1
	_live -= 1
