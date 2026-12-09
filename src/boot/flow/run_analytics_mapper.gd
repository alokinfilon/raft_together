class_name RunAnalyticsMapper
extends RefCounted
## Turns the facts of one run into counted events. Disposed with the run. The run id is not sent.

var _analytics: IAnalytics
var _level_id: String
var _next_attempt: Callable
var _bag := SubscriptionBag.new()
var _started := false


## next_attempt returns the number of runs started in this app session, counting this one.
func _init(analytics: IAnalytics, events: RunEvents, level_id: String, next_attempt: Callable) -> void:
	_analytics = analytics
	_level_id = level_id
	_next_attempt = next_attempt
	_bag.add(events.phase_changed.subscribe(_on_phase))
	_bag.add(events.checkpoint_reached.subscribe(_on_checkpoint))
	_bag.add(events.run_finished.subscribe(_on_finished))


func dispose() -> void:
	_bag.dispose()


func _on_phase(change: PhaseChange) -> void:
	if change.to == RunPhase.Value.ACTIVE and not _started:
		_started = true
		_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.RUN_STARTED, _level_id, int(_next_attempt.call())))


func _on_checkpoint(info: CheckpointInfo) -> void:
	_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.CHECKPOINT_REACHED, _level_id, info.index))


func _on_finished(result: RunResult) -> void:
	_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.RUN_FINISHED, _level_id,
		int(result.outcome), int(result.seconds * 1000.0)))
