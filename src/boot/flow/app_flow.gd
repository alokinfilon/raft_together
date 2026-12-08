class_name AppFlow
extends AppCommands
## The only writer of the application state.

const LOAD_FAILED_KEY := "error.load_failed"

var state: AppState.Value = AppState.Value.BOOTING
## Set when returning to the menu after a failure.
var menu_message_key := ""
## Set by boot: shows a finished run.
var present_result := Callable()
## Set by boot: where results are kept.
var profile: ProfileRepository
var _level_id := ""
var _applied_run: RunId

var _loading: PauseHold

var _scenes: SceneFlow
var _pause: IPauseService
var _events: AppEvents
var _log: ILog


func _init(scenes: SceneFlow, pause: IPauseService, events: AppEvents, log: ILog) -> void:
	_scenes = scenes
	_pause = pause
	_events = events
	_log = log


func play_level(level_id: String) -> void:
	play_level_async(level_id)


func retry() -> void:
	retry_async()


func next() -> void:
	next_async()


func go_home() -> void:
	go_home_async()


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


## Disposes the run and composes a new one; the scene stays.
func retry_async() -> OpStatus.Value:
	if state != AppState.Value.IN_RUN:
		return _refuse("retry")
	_move(AppState.Value.UNLOADING)
	_move(AppState.Value.LOADING_LEVEL)
	return await _finish_load_async(await _scenes.reload_run_async())


## A run's result is applied once, and written before anyone is shown it.
func apply_result(result: RunResult) -> void:
	if result.run_id.equals(_applied_run):
		return
	_applied_run = result.run_id
	if profile != null and profile.apply_run_result(result):
		profile.commit(CommitReason.Value.RUN_END)
	_log.write(ILog.Category.FLOW, ILog.Level.INFO, "Run %s after %.1f s, %d hits"
		% [RunOutcome.Value.keys()[result.outcome], result.seconds, result.hit_count])
	if present_result.is_valid():
		present_result.call(result)


## The level after this one in the catalogue; after the last, the menu.
func next_async() -> OpStatus.Value:
	if state != AppState.Value.IN_RUN:
		return _refuse("next")
	var following := _scenes.catalogue.next_id(_level_id)
	if following.is_empty():
		return await go_home_async()
	_level_id = following
	_move(AppState.Value.UNLOADING)
	return await _load_async()


## Gives up on a level that is still loading.
func cancel_load() -> void:
	if state == AppState.Value.LOADING_LEVEL:
		_scenes.cancel_load()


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
		menu_message_key = "" if status == OpStatus.Value.CANCELLED else LOAD_FAILED_KEY
		_move(AppState.Value.MENU)
	return status


## The game stays paused while loading and unloading.
func _move(next: AppState.Value) -> void:
	state = next
	match next:
		AppState.Value.LOADING_LEVEL, AppState.Value.UNLOADING:
			if _loading == null:
				_loading = _pause.acquire(PauseReason.Value.LOADING)
			if next == AppState.Value.UNLOADING:
				_scenes.leave_run()
		AppState.Value.MENU, AppState.Value.IN_RUN:
			if next == AppState.Value.IN_RUN:
				_scenes.begin_run()
			if _loading != null:
				_loading.dispose()
				_loading = null
	_events.app_state_changed.publish(next)


func _refuse(request: String) -> OpStatus.Value:
	_log.write(ILog.Category.FLOW, ILog.Level.WARNING,
		"Refused %s while %s" % [request, AppState.Value.keys()[state]])
	return OpStatus.Value.UNAVAILABLE
