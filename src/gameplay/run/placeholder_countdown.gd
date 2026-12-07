class_name PlaceholderCountdown
extends RefCounted
## Moves COUNTDOWN to ACTIVE after a number of ticks. Phase 7's referee replaces it.

var _remaining: int


func _init(ticks: int) -> void:
	_remaining = ticks


func step(machine: RunStateMachine) -> void:
	if machine.phase != RunPhase.Value.COUNTDOWN:
		return
	_remaining -= 1
	if _remaining <= 0:
		machine.try_move(RunPhase.Value.ACTIVE)
