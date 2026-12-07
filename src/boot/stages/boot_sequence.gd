class_name BootSequence
extends RefCounted
## Runs the stages in order. Optional ones fall back; a required failure stops, and a later
## run_async starts again at that stage.

## One {name, milliseconds, status} per stage run.
var records: Array[Dictionary] = []
var failed_stage := ""

var _stages: Array[BootStage]
var _clock: IClock
var _frame: Signal
var _cancel: CancelFlag
var _log: ILog
var _next := 0
var _running := false


func _init(stages: Array[BootStage], clock: IClock, frame: Signal, cancel: CancelFlag, log: ILog) -> void:
	_stages = stages
	_clock = clock
	_frame = frame
	_cancel = cancel
	_log = log


func run_async() -> OpStatus.Value:
	if _running:
		return OpStatus.Value.UNAVAILABLE
	_running = true
	failed_stage = ""
	var outcome := OpStatus.Value.SUCCEEDED
	while _next < _stages.size():
		var stage := _stages[_next]
		var started := _clock.since_start()
		var status: OpStatus.Value = await Deadline.met_async(
			stage.work, stage.deadline_seconds, _clock, _frame, _cancel, _log)
		var milliseconds := int((_clock.since_start() - started) * 1000.0)
		records.append({"name": stage.name, "milliseconds": milliseconds, "status": status})
		_log.write(ILog.Category.BOOT, ILog.Level.INFO, "Stage %d %s: %s in %d ms"
			% [_next + 1, stage.name, OpStatus.Value.keys()[status], milliseconds])
		if status == OpStatus.Value.CANCELLED:
			outcome = status
			break
		if status != OpStatus.Value.SUCCEEDED:
			if stage.required:
				_log.failure(ILog.Category.BOOT, stage.name, "required stage failed")
				failed_stage = stage.name
				outcome = status
				break
			_log.write(ILog.Category.BOOT, ILog.Level.WARNING, "Stage %s uses its fallback" % stage.name)
			if stage.fallback.is_valid():
				stage.fallback.call(status)
		_next += 1
	_running = false
	return outcome
