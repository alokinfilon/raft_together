class_name RunTicker
extends Node
## The only gameplay object stepped by the physics loop. It sits under a pausable node.
##
## Godot delivers the contacts of a physics step at the start of the next physics frame,
## before any _physics_process. So the post step of tick N runs there, first.

## The run clock: ticks stepped so far. Wall time is never used for rules.
var tick := 0

var _machine: RunStateMachine
var _movers: Array[IRunMover]
var _countdown: PlaceholderCountdown
var _post_due := false
var _stopped := true


func construct(machine: RunStateMachine, movers: Array[IRunMover], countdown: PlaceholderCountdown) -> void:
	_machine = machine
	_movers = movers
	_countdown = countdown
	_stopped = false


func stop() -> void:
	_stopped = true
	_post_due = false


func _physics_process(delta: float) -> void:
	if _stopped:
		return
	if _post_due:
		_post_due = false
		_countdown.step(_machine)
	var phase := _machine.phase
	if phase != RunPhase.Value.COUNTDOWN and phase != RunPhase.Value.ACTIVE and phase != RunPhase.Value.RECOVERING:
		return
	tick += 1
	var run_time := tick * delta
	for mover in _movers:
		mover.pose(run_time)
	_post_due = true
