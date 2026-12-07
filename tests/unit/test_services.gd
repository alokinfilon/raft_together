extends "res://tests/test_case.gd"

const Doubles := preload("res://tests/support/doubles.gd")


func test_consent_is_denied_until_granted_and_announces_changes() -> void:
	var consent := ConsentService.new()
	var changes := [0]
	consent.changed.subscribe(func(_c: int) -> void: changes[0] += 1)
	for category: int in ConsentCategory.Value.values():
		check(not consent.is_allowed(category), "denied by default")
	consent.set_allowed(ConsentCategory.Value.ANALYTICS, true)
	consent.set_allowed(ConsentCategory.Value.ANALYTICS, true)
	equal(changes[0], 1, "one change")


func test_denied_analytics_is_dropped_and_never_replayed() -> void:
	var consent := ConsentService.new()
	var spy := Doubles.SpyAnalytics.new()
	var gated := ConsentGatedAnalytics.new(spy, consent)
	gated.track(AnalyticsEvent.new(AnalyticsEvent.Kind.APP_READY))
	consent.set_allowed(ConsentCategory.Value.ANALYTICS, true)
	equal(spy.tracked.size(), 0, "nothing replayed")
	gated.track(AnalyticsEvent.new(AnalyticsEvent.Kind.APP_READY))
	equal(spy.tracked.size(), 1, "forwarded while granted")


func test_remote_config_stays_in_range() -> void:
	var config := DefaultRemoteConfig.new()
	equal(config.value_for(RemoteKey.new("a", 5.0, 0.0, 10.0)), 5.0, "default")
	equal(config.value_for(RemoteKey.new("b", 50.0, 0.0, 10.0)), 10.0, "clamped")


func test_scope_releases_newest_first_once() -> void:
	var scope := AppScope.new()
	var order: Array = []
	scope.own(func() -> void: order.append(1))
	scope.own(func() -> void: order.append(2))
	scope.dispose()
	scope.dispose()
	equal(order, [2, 1], "order")
	check(scope.cancel.cancelled, "cancelled")


func test_a_failing_release_does_not_stop_the_others() -> void:
	expected_errors = 1
	var scope := AppScope.new()
	var order: Array = []
	scope.own(func() -> void: order.append("kept"))
	scope.own(func() -> void:
		var nothing: Array = []
		nothing[1] = 0)
	scope.dispose()
	equal(order, ["kept"], "the earlier release ran")


func _broken_operation() -> OpStatus.Value:
	var nothing: Array = []
	nothing[1] = 0
	return OpStatus.Value.SUCCEEDED


func test_an_operation_stopped_by_an_error_reads_as_failed() -> void:
	expected_errors = 1
	equal(_broken_operation(), OpStatus.Value.FAILED, "status")
