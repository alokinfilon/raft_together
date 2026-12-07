class_name AppFlow
extends RefCounted
## The only writer of the application state.

const LOAD_FAILED_KEY := "error.load_failed"

var state: AppState.Value = AppState.Value.BOOTING
## Set when returning to the menu after a failure.
var menu_message_key := ""
var _level_id := ""

var _scenes: ISceneFlow
var _events: AppEvents
var _log: ILog


func _init(scenes: ISceneFlow, events: AppEvents, log: ILog) -> void:
	_scenes = scenes
	_events = events
	_log = log


func enter_menu() -> OpStatus.Value:
	if state != AppState.Value.BOOTING:
		return _refuse("enter_menu")
	_move(AppState.Value.MENU)
	return OpStatus.Value.SUCCEEDED


func play_level_async(level_id: String) -> OpStatus.Value:
	if state != AppState.Value.MENU:
		return _refuse("play_level")
	_level_id = level_id
	return await _load_async()


## Reloading a run keeps the scene; Phase 4 rebuilds the run itself.
func retry_async() -> OpStatus.Value:
	if state != AppState.Value.IN_RUN:
		return _refuse("retry")
	_move(AppState.Value.UNLOADING)
	_move(AppState.Value.LOADING_LEVEL)
	return await _finish_load_async(await _scenes.reload_run_async())


## There is one level until Phase 9, so next plays it again.
func next_async() -> OpStatus.Value:
	return await retry_async()


func go_home_async() -> OpStatus.Value:
	if state != AppState.Value.IN_RUN:
		return _refuse("go_home")
	_move(AppState.Value.UNLOADING)
	var status: OpStatus.Value = await _scenes.unload_run_async()
	menu_message_key = ""
	_move(AppState.Value.MENU)
	return status


func _load_async() -> OpStatus.Value:
	menu_message_key = ""
	_move(AppState.Value.LOADING_LEVEL)
	return await _finish_load_async(await _scenes.load_run_async(_level_id))


func _finish_load_async(status: OpStatus.Value) -> OpStatus.Value:
	if status == OpStatus.Value.SUCCEEDED:
		_move(AppState.Value.IN_RUN)
	else:
		await _scenes.unload_run_async()
		menu_message_key = LOAD_FAILED_KEY
		_move(AppState.Value.MENU)
	return status


func _move(next: AppState.Value) -> void:
	state = next
	_events.app_state_changed.publish(next)


func _refuse(request: String) -> OpStatus.Value:
	_log.write(ILog.Category.FLOW, ILog.Level.WARNING,
		"Refused %s while %s" % [request, AppState.Value.keys()[state]])
	return OpStatus.Value.UNAVAILABLE
