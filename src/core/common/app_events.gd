class_name AppEvents
extends RefCounted
## Application-wide facts. Only the owner named beside each signal publishes it.

## Payload AppState.Value. Publisher: AppFlow.
var app_state_changed: EventSignal
## Payload LifecycleState.Value. Publisher: LifecycleRelay.
var lifecycle_changed: EventSignal
## Payload bool, paused or not. Publisher: PauseService, on change only.
var pause_changed: EventSignal
## Payload MemoryPressure.Value. Publisher: LifecycleRelay.
var low_memory: EventSignal
## Payload ProfileSavedInfo. Publisher: the profile repository, from Phase 13.
var profile_saved: EventSignal
## Payload SettingChange. Publisher: the settings store, from Phase 13.
var settings_changed: EventSignal


func _init(log: ILog) -> void:
	app_state_changed = EventSignal.new("app_state_changed", log)
	lifecycle_changed = EventSignal.new("lifecycle_changed", log)
	pause_changed = EventSignal.new("pause_changed", log)
	low_memory = EventSignal.new("low_memory", log)
	profile_saved = EventSignal.new("profile_saved", log)
	settings_changed = EventSignal.new("settings_changed", log)


func subscriber_count() -> int:
	return app_state_changed.subscriber_count() + lifecycle_changed.subscriber_count() \
		+ pause_changed.subscriber_count() + low_memory.subscriber_count() \
		+ profile_saved.subscriber_count() + settings_changed.subscriber_count()


func dispose() -> void:
	app_state_changed.dispose()
	lifecycle_changed.dispose()
	pause_changed.dispose()
	low_memory.dispose()
	profile_saved.dispose()
	settings_changed.dispose()
