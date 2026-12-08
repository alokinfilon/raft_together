class_name SceneFlow
extends ISceneFlow
## The only loader and unloader of scenes, and the holder of the current run. Every load has
## a deadline; one that finishes late is thrown away. level_id is ignored until Phase 9.

## Null while no run exists.
var current_run: RunScope
## Set by the input boot stage. A run cannot start without it.
var intent: IIntentSource
## Temporary until Phase 9's level definitions.
var level_prefab: PackedScene
var raft: RaftDefinition
var tuning: TuningProfile
## Given to every run as the first listener for its result.
var on_finished := Callable()

var _loader: SceneLoader
var _composer: RunComposer
var _deadline_seconds: float
var _clock: IClock
var _frame: Signal
var _cancel: CancelFlag
var _log: ILog
var _busy := false
var _level_id := ""
## Counts load attempts, so a late load knows it is no longer wanted.
var _attempt := 0


func _init(loader: SceneLoader, composer: RunComposer, deadline_seconds: float, clock: IClock,
		frame: Signal, cancel: CancelFlag, log: ILog) -> void:
	_loader = loader
	_composer = composer
	_deadline_seconds = deadline_seconds
	_clock = clock
	_frame = frame
	_cancel = cancel
	_log = log


func is_busy() -> bool:
	return _busy


func load_run_async(level_id: String) -> OpStatus.Value:
	if _busy:
		return OpStatus.Value.UNAVAILABLE
	_level_id = level_id
	return await _guarded_async(_load_and_compose, "load")


## Disposes the run and builds a new one in the same scene.
func reload_run_async() -> OpStatus.Value:
	if _busy or not _loader.is_play_loaded():
		return OpStatus.Value.UNAVAILABLE
	return await _guarded_async(_recompose, "reload")


func unload_run_async() -> OpStatus.Value:
	if _busy:
		return OpStatus.Value.UNAVAILABLE
	_busy = true
	_dispose_run()
	var status: OpStatus.Value = await _loader.unload_play_async()
	_busy = false
	return status


func begin_run() -> void:
	if current_run != null:
		current_run.begin()


func leave_run() -> void:
	if current_run != null:
		current_run.leave()


## For application quit.
func dispose() -> void:
	_attempt += 1
	_dispose_run()


func _guarded_async(work: Callable, what: String) -> OpStatus.Value:
	_busy = true
	_attempt += 1
	var started := _clock.since_start()
	var status: OpStatus.Value = await Deadline.met_async(
		work.bind(_attempt), _deadline_seconds, _clock, _frame, _cancel, _log)
	if status == OpStatus.Value.SUCCEEDED:
		_log.write(ILog.Category.FLOW, ILog.Level.INFO, "Run %s in %d ms"
			% [what, int((_clock.since_start() - started) * 1000.0)])
	else:
		_attempt += 1
		_log.failure(ILog.Category.FLOW, what, OpStatus.Value.keys()[status])
		_dispose_run()
		await _loader.unload_play_async()
	_busy = false
	return status


func _load_and_compose(attempt: int) -> OpStatus.Value:
	var status: OpStatus.Value = await _loader.load_play_async()
	if attempt != _attempt:
		await _loader.unload_play_async()
		return status
	if status != OpStatus.Value.SUCCEEDED:
		return status
	return await _compose(attempt)


func _recompose(attempt: int) -> OpStatus.Value:
	_dispose_run()
	await _frame  # the old run's nodes are gone before the new ones exist
	if attempt != _attempt:
		return OpStatus.Value.CANCELLED
	return await _compose(attempt)


func _compose(attempt: int) -> OpStatus.Value:
	var request := RunRequest.new(_level_id, intent)
	var play := _loader.play_root()
	if play != null:
		request.anchor = play.get_node_or_null(^"PlaySceneAnchor") as PlaySceneAnchor
	request.level_prefab = level_prefab
	request.raft = raft
	request.tuning = tuning
	request.on_finished = on_finished
	var result: ComposeResult = await _composer.compose_async(request, play, _cancel)
	if attempt != _attempt:
		if result.scope != null:
			result.scope.dispose()
		return OpStatus.Value.CANCELLED
	current_run = result.scope
	return result.status


func _dispose_run() -> void:
	if current_run != null:
		current_run.dispose()
		current_run = null
