extends "res://tests/test_case.gd"
## Phase 29: what is counted, and what is never carried. Decision 0029.

const Doubles := preload("res://tests/support/doubles.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")

var _log := RecordingLog.new()
var _count := 0


func _next() -> int:
	_count += 1
	return _count


func _result(outcome: RunOutcome.Value) -> RunResult:
	var result := RunResult.new()
	result.level_id = "level.a"
	result.outcome = outcome
	result.seconds = 12.5
	return result


func test_an_event_has_four_fields_and_no_identifier() -> void:
	var names := PackedStringArray()
	for property: Dictionary in AnalyticsEvent.new(AnalyticsEvent.Kind.APP_READY).get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(String(property.name))
	names.sort()
	equal(names, PackedStringArray(["content_id", "duration_ms", "kind", "value"]), "the whole shape")
	equal(AnalyticsEvent.Kind.size(), 7, "the seven kinds of the plan")


func test_a_run_is_counted_from_start_through_checkpoints_to_the_end() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var events := RunEvents.new(_log)
	var mapper := RunAnalyticsMapper.new(spy, events, "level.a", _next)
	events.phase_changed.publish(PhaseChange.new(RunPhase.Value.COUNTDOWN, RunPhase.Value.ACTIVE))
	events.phase_changed.publish(PhaseChange.new(RunPhase.Value.ACTIVE, RunPhase.Value.ACTIVE))
	events.checkpoint_reached.publish(CheckpointInfo.new(2))
	events.run_finished.publish(_result(RunOutcome.Value.WON))
	equal(spy.tracked, [AnalyticsEvent.Kind.RUN_STARTED, AnalyticsEvent.Kind.CHECKPOINT_REACHED,
		AnalyticsEvent.Kind.RUN_FINISHED] as Array[int], "started once")
	equal(spy.events[0].content_id, "level.a", "the level")
	equal(spy.events[0].value, 1, "first run of the session")
	equal(spy.events[1].value, 2, "checkpoint index")
	equal(spy.events[2].value, int(RunOutcome.Value.WON), "outcome code")
	equal(spy.events[2].duration_ms, 12500, "time played")
	mapper.dispose()
	events.checkpoint_reached.publish(CheckpointInfo.new(3))
	equal(spy.events.size(), 3, "silent once disposed")
	events.dispose()


func test_a_run_that_never_goes_active_counts_nothing_started() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var events := RunEvents.new(_log)
	var mapper := RunAnalyticsMapper.new(spy, events, "level.a", _next)
	events.phase_changed.publish(PhaseChange.new(RunPhase.Value.PREPARING, RunPhase.Value.COUNTDOWN))
	equal(spy.events.size(), 0, "nothing")
	equal(_count, 0, "the session counter did not move")
	mapper.dispose()
	events.dispose()


func test_app_facts_are_bucketed_and_only_trouble_is_counted() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var events := AppEvents.new(_log)
	var mapper := AppAnalyticsMapper.new(spy, events, func(key: StringName) -> int: return 1 if key == &"x" else 0)
	mapper.app_ready(500)
	mapper.app_ready(1500)
	mapper.app_ready(9000)
	equal([spy.events[0].value, spy.events[1].value, spy.events[2].value], [0, 1, 3], "boot buckets")
	mapper.profile_loaded(ProfileStatus.Value.HEALTHY)
	equal(spy.events.size(), 3, "a healthy profile is not counted")
	mapper.profile_loaded(ProfileStatus.Value.RECOVERED_FROM_BACKUP)
	equal(spy.events[3].kind, AnalyticsEvent.Kind.SAVE_RECOVERED, "recovery counted")
	mapper.load_failed("level.a", OpStatus.Value.FAILED)
	equal(spy.events[4].kind, AnalyticsEvent.Kind.LOAD_FAILED, "load failure counted")
	equal(spy.events[4].content_id, "level.a", "which level")
	events.settings_changed.publish(SettingChange.new(&"x"))
	equal(spy.events[5].kind, AnalyticsEvent.Kind.SETTINGS_CHANGED, "setting counted")
	equal([spy.events[5].content_id, spy.events[5].value], ["x", 1], "its id and coarse value")
	mapper.dispose()
	events.settings_changed.publish(SettingChange.new(&"x"))
	equal(spy.events.size(), 6, "silent once disposed")
	events.dispose()


func test_nothing_is_forwarded_without_consent() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var consent := ConsentService.new()
	var gate := ConsentGatedAnalytics.new(spy, consent)
	var mapper := AppAnalyticsMapper.new(gate, AppEvents.new(_log))
	mapper.app_ready(100)
	mapper.load_failed("level.a", OpStatus.Value.FAILED)
	equal(spy.events.size(), 0, "dropped while denied")
	mapper.dispose()
