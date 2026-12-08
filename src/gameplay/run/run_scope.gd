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
## The level's contact zones by entity id; id 0 is no entity.
var _entities: Array[ContactZone] = [null]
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
func register(zone: ContactZone) -> void:
	zone.construct(_entities.size(), contacts)
	_entities.append(zone)


## Null when the id is not one of the level's.
func entity(id: int) -> ContactZone:
	return _entities[id] if id > 0 and id < _entities.size() else null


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
