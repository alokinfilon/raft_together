class_name PlatformPolicy
extends RefCounted
## The only writer of the frame cap and screen sleep. One cap until Phase 30.

const FRAME_CAP := 30

## The screen stays on only while a run is being played.
var keeps_screen_on := false

var _bag := SubscriptionBag.new()
var _previous_cap := 0
var _in_run := false
var _paused := false


func _init(events: AppEvents, pause: IPauseService) -> void:
	_previous_cap = Engine.max_fps
	Engine.max_fps = FRAME_CAP
	DisplayServer.screen_set_keep_on(false)  # the engine keeps it on unless told
	_paused = pause.is_paused()
	_bag.add(events.app_state_changed.subscribe(_on_app_state))
	_bag.add(events.pause_changed.subscribe(_on_pause))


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
