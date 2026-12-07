class_name RunStateMachine
extends RefCounted
## The only writer of the run phase. Anything not in the table is refused and logged.
## LEAVING is final. A new attempt gets a new machine.

const TABLE := {
	RunPhase.Value.PREPARING: [RunPhase.Value.COUNTDOWN, RunPhase.Value.LEAVING],
	RunPhase.Value.COUNTDOWN: [RunPhase.Value.ACTIVE, RunPhase.Value.LEAVING],
	RunPhase.Value.ACTIVE: [RunPhase.Value.RECOVERING, RunPhase.Value.WON, RunPhase.Value.LOST, RunPhase.Value.LEAVING],
	RunPhase.Value.RECOVERING: [RunPhase.Value.ACTIVE, RunPhase.Value.LEAVING],
	RunPhase.Value.WON: [RunPhase.Value.LEAVING],
	RunPhase.Value.LOST: [RunPhase.Value.LEAVING],
	RunPhase.Value.LEAVING: [],
}

var phase: RunPhase.Value = RunPhase.Value.PREPARING
## Phase to Callable. Set by whoever composes the run.
var entry_actions := {}
var exit_actions := {}

var _events: RunEvents
var _log: ILog
var _moving := false


func _init(events: RunEvents, log: ILog) -> void:
	_events = events
	_log = log


func try_move(next: RunPhase.Value) -> bool:
	if _moving:
		# a handler asking for the next phase must wait for a later tick
		_refuse(next, "requested from inside a phase change")
		return false
	if not next in TABLE[phase]:
		_refuse(next, "not in the table")
		return false
	_moving = true
	var previous := phase
	if exit_actions.has(previous):
		(exit_actions[previous] as Callable).call()
	phase = next
	if entry_actions.has(next):
		(entry_actions[next] as Callable).call()
	_events.phase_changed.publish(PhaseChange.new(previous, next))
	_moving = false
	return true


func _refuse(next: RunPhase.Value, why: String) -> void:
	_log.write(ILog.Category.RUN, ILog.Level.WARNING, "Refused %s to %s: %s"
		% [RunPhase.Value.keys()[phase], RunPhase.Value.keys()[next], why])
