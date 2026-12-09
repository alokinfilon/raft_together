class_name PlatformPolicy
extends RefCounted
## The only writer of the frame cap and screen sleep.

const FRAME_CAP := 30
const HIGH_FRAME_CAP := 60

## The screen stays on only while a run is being played.
var keeps_screen_on := false

var _bag := SubscriptionBag.new()
var _previous_cap := 0
var _in_run := false
var _paused := false
var _high_fps := false


func _init(events: AppEvents, pause: IPauseService, settings: ISettingsStore = null) -> void:
	_previous_cap = Engine.max_fps
	_high_fps = settings != null and bool(settings.get_value(SettingKeys.high_fps()))
	Engine.max_fps = HIGH_FRAME_CAP if _high_fps else FRAME_CAP
	DisplayServer.screen_set_keep_on(false)  # the engine keeps it on unless told
	_paused = pause.is_paused()
	_bag.add(events.app_state_changed.subscribe(_on_app_state))
	_bag.add(events.pause_changed.subscribe(_on_pause))
	if settings != null:
		_bag.add(events.settings_changed.subscribe(func(change: SettingChange) -> void:
			if change.key == SettingKeys.high_fps().name:
				set_high_fps(bool(settings.get_value(SettingKeys.high_fps())))))


func set_high_fps(enabled: bool) -> void:
	if _high_fps == enabled:
		return
	_high_fps = enabled
	Engine.max_fps = HIGH_FRAME_CAP if _high_fps else FRAME_CAP


func dispose() -> void:
	_bag.dispose()
	Engine.max_fps = _previous_cap
	_in_run = false
	_apply()


func _on_app_state(state: AppState.Value) -> void:
	_in_run = state == AppState.Value.IN_RUN
	_apply()


func _on_pause(paused: bool) -> void:
	_paused = paused
	_apply()


func _apply() -> void:
	var wanted := _in_run and not _paused
	if wanted == keeps_screen_on:
		return
	keeps_screen_on = wanted
	DisplayServer.screen_set_keep_on(wanted)
