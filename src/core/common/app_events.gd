class_name AppEvents
extends RefCounted
## Application-wide facts. Only the owner named beside each signal publishes it.

## Payload AppState.Value. Publisher: AppFlow.
var app_state_changed: EventSignal


func _init(log: ILog) -> void:
	app_state_changed = EventSignal.new("app_state_changed", log)


func dispose() -> void:
	app_state_changed.dispose()
