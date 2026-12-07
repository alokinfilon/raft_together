class_name SceneFlow
extends ISceneFlow
## The only loader and unloader of scenes. Every load has a deadline; a load that finishes
## late is unloaded again. level_id is accepted and ignored until Phase 9.

var _loader: SceneLoader
var _deadline_seconds: float
var _clock: IClock
var _frame: Signal
var _cancel: CancelFlag
var _log: ILog
var _busy := false
## Counts load attempts, so a late load knows it is no longer wanted.
var _attempt := 0


func _init(loader: SceneLoader, deadline_seconds: float, clock: IClock, frame: Signal,
		cancel: CancelFlag, log: ILog) -> void:
	_loader = loader
	_deadline_seconds = deadline_seconds
	_clock = clock
	_frame = frame
	_cancel = cancel
	_log = log


func is_busy() -> bool:
	return _busy


func load_run_async(_level_id: String) -> OpStatus.Value:
	if _busy:
		return OpStatus.Value.UNAVAILABLE
	_busy = true
	_attempt += 1
	var status: OpStatus.Value = await Deadline.met_async(
		_load_and_check.bind(_attempt), _deadline_seconds, _clock, _frame, _cancel, _log)
	if status != OpStatus.Value.SUCCEEDED:
		_attempt += 1
		_log.failure(ILog.Category.FLOW, "load", OpStatus.Value.keys()[status])
		await _loader.unload_play_async()
	_busy = false
	return status


## Nothing to rebuild yet: the loaded scene stays.
func reload_run_async() -> OpStatus.Value:
	if _busy or not _loader.is_play_loaded():
		return OpStatus.Value.UNAVAILABLE
	return OpStatus.Value.SUCCEEDED


func unload_run_async() -> OpStatus.Value:
	if _busy:
		return OpStatus.Value.UNAVAILABLE
	_busy = true
	var status: OpStatus.Value = await _loader.unload_play_async()
	_busy = false
	return status


func _load_and_check(attempt: int) -> OpStatus.Value:
	var status: OpStatus.Value = await _loader.load_play_async()
	if attempt != _attempt:
		await _loader.unload_play_async()
	return status
