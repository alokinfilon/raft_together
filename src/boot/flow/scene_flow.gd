class_name SceneFlow
extends ISceneFlow
## The only loader and unloader of scenes, and the holder of the current run and the current
## level's content lease. Every load has a deadline; one that finishes late is thrown away.

## Null while no run exists.
var current_run: RunScope
## The id of the loaded or loading level.
var level_id := ""
## Set by the input boot stage. A run cannot start without it.
var intent: IIntentSource
## Set by the content boot stage. Without them a load fails.
var catalogue: GameCatalogue
var content: IContentProvider
## Given to every run as the first listener for its result.
var on_finished := Callable()
## Told how far a load has come, 0 to 1, after each real step.
var on_progress := Callable()
## Told, when set, of each run start and of load failures. Null means nothing is counted.
var app_mapper: AppAnalyticsMapper
var analytics: IAnalytics

var _loader: SceneLoader
var _composer: RunComposer
var _deadline_seconds: float
var _clock: IClock
var _frame: Signal
## Ends with the application.
var _cancel: CancelFlag
var _log: ILog
var _busy := false
## Cancels the load in progress.
var _load_cancel := CancelFlag.new()
## Kept across retries of one level.
var _lease: ContentLease
var _lease_id := ""
## Counts load attempts, so a late load knows it is no longer wanted.
var _attempt := 0
## Runs started in this app session, for the analytics attempt index.
var _runs_started := 0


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


func load_run_async(id: String) -> OpStatus.Value:
	if _busy:
		return OpStatus.Value.UNAVAILABLE
	level_id = id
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
	_release_lease()
	var status: OpStatus.Value = await _loader.unload_play_async()
	_busy = false
	return status


func begin_run() -> void:
	if current_run != null:
		current_run.begin()


func leave_run() -> void:
	if current_run != null:
		current_run.leave()


## Gives up on a load in progress; it then ends as CANCELLED.
func cancel_load() -> void:
	_load_cancel.cancel()


## True while a content lease is held.
func holds_content() -> bool:
	return _lease != null


## For application quit.
func dispose() -> void:
	_attempt += 1
	_load_cancel.cancel()
	_dispose_run()
	_release_lease()


func _guarded_async(work: Callable, what: String) -> OpStatus.Value:
	_busy = true
	_attempt += 1
	_report(0.0)
	_load_cancel = CancelFlag.new()
	if _cancel.cancelled:
		_load_cancel.cancel()
	var started := _clock.since_start()
	var status: OpStatus.Value = await Deadline.met_async(
		work.bind(_attempt), _deadline_seconds, _clock, _frame, _load_cancel, _log)
	if status == OpStatus.Value.SUCCEEDED:
		_log.write(ILog.Category.FLOW, ILog.Level.INFO, "Run %s of %s in %d ms"
			% [what, level_id, int((_clock.since_start() - started) * 1000.0)])
	else:
		_attempt += 1
		var outcome := "%s %s: %s" % [what, level_id, OpStatus.Value.keys()[status]]
		if status == OpStatus.Value.CANCELLED:
			_log.write(ILog.Category.FLOW, ILog.Level.INFO, outcome)
		else:
			_log.failure(ILog.Category.FLOW, what, outcome)
			if app_mapper != null:
				app_mapper.load_failed(level_id, status)
		_dispose_run()
		_release_lease()
		await _loader.unload_play_async()
	_busy = false
	return status


func _load_and_compose(attempt: int) -> OpStatus.Value:
	if current_run != null:
		await _discard_run_async()
		if attempt != _attempt:
			return OpStatus.Value.CANCELLED
	if catalogue == null or content == null or catalogue.level(level_id) == null:
		_log.failure(ILog.Category.CONTENT, level_id, "not in the catalogue")
		return OpStatus.Value.FAILED
	if _lease_id != level_id:
		_release_lease()
	var status: OpStatus.Value = await _loader.load_play_async()
	if attempt != _attempt:
		await _loader.unload_play_async()
		return status
	if status != OpStatus.Value.SUCCEEDED:
		return status
	_report(0.4)
	if _lease == null:
		var wanted := level_id
		var lease: ContentLease = await content.load_async(wanted, _load_cancel)
		if attempt != _attempt:
			if lease != null:
				lease.dispose()
			return OpStatus.Value.CANCELLED
		if lease == null:
			return OpStatus.Value.FAILED
		_lease = lease
		_lease_id = wanted
	_report(0.7)
	return await _compose(attempt)


func _recompose(attempt: int) -> OpStatus.Value:
	await _discard_run_async()
	if attempt != _attempt:
		return OpStatus.Value.CANCELLED
	return await _compose(attempt)


func _compose(attempt: int) -> OpStatus.Value:
	if _lease == null:
		return OpStatus.Value.FAILED
	var request := RunRequest.new(catalogue.level(level_id), intent)
	var play := _loader.play_root()
	if play != null:
		request.anchor = play.get_node_or_null(^"PlaySceneAnchor") as PlaySceneAnchor
	request.level_prefab = _lease.content() as PackedScene
	request.on_finished = on_finished
	var result: ComposeResult = await _composer.compose_async(request, play, _load_cancel)
	if attempt != _attempt:
		if result.scope != null:
			result.scope.dispose()
		return OpStatus.Value.CANCELLED
	current_run = result.scope
	if result.status == OpStatus.Value.SUCCEEDED and analytics != null and current_run != null:
		current_run.bag.add(RunAnalyticsMapper.new(analytics, current_run.events, level_id, _count_run))
	if result.status == OpStatus.Value.SUCCEEDED:
		_report(1.0)
	return result.status


func _count_run() -> int:
	_runs_started += 1
	return _runs_started


## Queued nodes are freed after a frame's process step, and the signal comes before it:
## two frames, so the old run is gone before a new one exists.
func _discard_run_async() -> void:
	_dispose_run()
	await _frame
	await _frame


func _report(fraction: float) -> void:
	if on_progress.is_valid():
		on_progress.call(fraction)


func _dispose_run() -> void:
	if current_run != null:
		current_run.dispose()
		current_run = null


func _release_lease() -> void:
	if _lease != null:
		_lease.dispose()
		_lease = null
	_lease_id = ""
