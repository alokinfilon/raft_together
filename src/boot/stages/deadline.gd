class_name Deadline
extends RefCounted
## Waits for work, but never longer than its deadline, even if the work ignores everything.
## work returns an OpStatus.Value. A script error inside it also reads as FAILED.
## Time is counted frame by frame, so a spell in the background does not use up the deadline.

## The most one frame counts for.
const LONGEST_STEP := 0.25


class Waiting extends RefCounted:
	var done := false
	var abandoned := false
	var status := OpStatus.Value.FAILED


static func met_async(work: Callable, seconds: float, clock: IClock, frame: Signal,
		cancel: CancelFlag, log: ILog) -> OpStatus.Value:
	var waiting := Waiting.new()
	var left := seconds
	var last := clock.since_start()
	_run(work, waiting, log)
	while not waiting.done:
		if cancel.cancelled:
			waiting.abandoned = true
			return OpStatus.Value.CANCELLED
		var now := clock.since_start()
		left -= minf(now - last, LONGEST_STEP)
		last = now
		if left <= 0.0:
			waiting.abandoned = true
			return OpStatus.Value.TIMED_OUT
		await frame
	return waiting.status


static func _run(work: Callable, waiting: Waiting, log: ILog) -> void:
	var result: Variant = await work.call()
	if waiting.abandoned:
		log.write(ILog.Category.BOOT, ILog.Level.WARNING, "A result arrived after its deadline and was discarded")
		return
	if result is int:
		waiting.status = result as OpStatus.Value
	waiting.done = true
