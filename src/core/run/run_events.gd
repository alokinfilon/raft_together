class_name RunEvents
extends RefCounted
## Facts about one run. Disposed with the run.

## Payload PhaseChange. Publisher: RunStateMachine.
var phase_changed: EventSignal


func _init(log: ILog) -> void:
	phase_changed = EventSignal.new("phase_changed", log)


func dispose() -> void:
	phase_changed.dispose()
