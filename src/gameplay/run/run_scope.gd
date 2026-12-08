class_name RunScope
extends RefCounted
## One attempt: everything in it is created together and disposed together.

var run_id: RunId
var cancel := CancelFlag.new()
var events: RunEvents
var bag := SubscriptionBag.new()
var ticker: RunTicker
var intent: IIntentSource
var motor: RaftMotor
var level: LevelRoot
var energy: EnergyModel
var referee: RunReferee
## Where contact components of this run report.
var contacts := ContactResolver.new()
var phase: RunPhase.Value:
	get:
		return _machine.phase

var _machine: RunStateMachine
var _releases: Array[Callable] = []
## The pools of this run, one for each spawner.
var pools: Array[ActorPool] = []
## Contact zones by entity id. An id is never used twice in a run; 0 is no entity.
var _entities := {}
var _last_id := 0
var _disposed := false


func _init(id: RunId, run_events: RunEvents, machine: RunStateMachine) -> void:
	run_id = id
	events = run_events
	_machine = machine


func begin() -> void:
	_machine.try_move(RunPhase.Value.COUNTDOWN)


func leave() -> void:
	if _machine.phase != RunPhase.Value.LEAVING:
		_machine.try_move(RunPhase.Value.LEAVING)


## Gives the zone its id and where to report.
func register(zone: ContactZone) -> int:
	_last_id += 1
	zone.construct(_last_id, contacts)
	_entities[_last_id] = zone
	return _last_id


## For a zone going back to its pool.
func release(zone: ContactZone) -> void:
	_entities.erase(zone.entity_id)


## Null when nothing in the run has the id now.
func entity(id: int) -> ContactZone:
	return _entities.get(id)


## Released after the subscriptions, newest first.
func own(release: Callable) -> void:
	if _disposed:
		release.call()
		return
	_releases.append(release)


func is_disposed() -> bool:
	return _disposed


func dispose() -> void:
	if _disposed:
		return
	_disposed = true
	if is_instance_valid(ticker):
		ticker.stop()
	if intent != null:
		intent.reset()
	leave()
	cancel.cancel()
	bag.dispose()
	while not _releases.is_empty():
		var release: Callable = _releases.pop_back()
		if release.is_valid():
			release.call()  # a failing release does not stop the others
	events.dispose()
	_entities.clear()
	pools.clear()
