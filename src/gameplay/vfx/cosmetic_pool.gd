class_name CosmeticPool
extends RefCounted
## Bounded pool of VfxBurst nodes with low-memory trimming.

const DEFAULT_CAPACITY := 24
const LOW_MEMORY_CAPACITY := 8
const LOW_MEMORY_KEEP_IDLE := 2

var _parent: Node3D
var _capacity := DEFAULT_CAPACITY
var _idle: Array[VfxBurst] = []
var _active: Array[VfxBurst] = []


func _init(parent: Node3D, prewarm := 6, capacity := DEFAULT_CAPACITY) -> void:
	_parent = parent
	_capacity = maxi(1, capacity)
	for i in mini(prewarm, _capacity):
		var burst := _create_burst()
		_idle.append(burst)


func spawn(kind: VfxBurst.Kind, at: Vector3, direction := Vector3.BACK) -> VfxBurst:
	var burst := _acquire()
	if burst == null:
		return null
	_active.append(burst)
	burst.play(kind, at, direction)
	return burst


func step(delta: float) -> void:
	var i := _active.size() - 1
	while i >= 0:
		var burst := _active[i]
		if burst.step(delta):
			burst.reset_for_reuse()
			_active.remove_at(i)
			if _idle.size() + _active.size() <= _capacity:
				_idle.append(burst)
			else:
				_free_burst(burst)
		i -= 1


## Drops idle instances and lowers capacity when the OS signals low memory.
func trim_low_memory() -> int:
	_capacity = mini(_capacity, LOW_MEMORY_CAPACITY)
	var freed := 0
	while _idle.size() > LOW_MEMORY_KEEP_IDLE:
		var burst: VfxBurst = _idle.pop_back()
		_free_burst(burst)
		freed += 1
	return freed


func active_count() -> int:
	return _active.size()


func idle_count() -> int:
	return _idle.size()


func capacity() -> int:
	return _capacity


func dispose() -> void:
	for burst in _active:
		_free_burst(burst)
	for burst in _idle:
		_free_burst(burst)
	_active.clear()
	_idle.clear()


func _acquire() -> VfxBurst:
	if not _idle.is_empty():
		return _idle.pop_back()
	if _active.size() < _capacity:
		return _create_burst()
	if not _active.is_empty():
		var oldest: VfxBurst = _active.pop_front()
		oldest.reset_for_reuse()
		return oldest
	return null


func _create_burst() -> VfxBurst:
	var burst := VfxBurst.new()
	if _parent != null:
		_parent.add_child(burst)
	return burst


func _free_burst(burst: VfxBurst) -> void:
	if burst == null:
		return
	if burst.get_parent() != null:
		burst.get_parent().remove_child(burst)
	burst.queue_free()
