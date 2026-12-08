class_name RunTicker
extends Node
## The only gameplay object stepped by the physics loop. It sits under a pausable node.
##
## Godot delivers the contacts of a physics step at the start of the next physics frame,
## before any _physics_process. So the post step of tick N runs there, first.

## The run clock: ticks stepped so far. Wall time is never used for rules.
var tick := 0
## The intent in force for the current tick.
var applied := RaftIntent.new()

var _machine: RunStateMachine
var _movers: Array[IRunMover]
var _referee: RunReferee
var _source: IIntentSource
var _motor: RaftMotor
var _post_due := false
var _stopped := true


func construct(machine: RunStateMachine, source: IIntentSource, motor: RaftMotor,
		movers: Array[IRunMover], referee: RunReferee) -> void:
	_machine = machine
	_source = source
	_motor = motor
	_movers = movers
	_referee = referee
	_stopped = false


func stop() -> void:
	_stopped = true
	_post_due = false


func _physics_process(delta: float) -> void:
	if _stopped:
		return
	if _post_due:
		_post_due = false
		_referee.step(tick, delta, applied)
	var phase := _machine.phase
	if phase != RunPhase.Value.COUNTDOWN and phase != RunPhase.Value.ACTIVE and phase != RunPhase.Value.RECOVERING:
		return
	tick += 1
	applied = _referee.gate(_source.sample(tick))
	# every checkpoint is the start until Phase 9 gives levels their own
	if _referee.take_respawn() != RunReferee.NO_RESPAWN:
		_motor.respawn()
	_motor.apply(applied)
	var run_time := tick * delta
	for mover in _movers:
		mover.pose(run_time)
	_post_due = true
