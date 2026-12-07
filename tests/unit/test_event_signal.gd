extends "res://tests/test_case.gd"

const RecordingLog := preload("res://tests/support/recording_log.gd")


func test_publish_calls_handlers_in_order() -> void:
	var signal_under_test := EventSignal.new("t")
	var seen: Array[String] = []
	signal_under_test.subscribe(func(v: int) -> void: seen.append("a%d" % v))
	signal_under_test.subscribe(func(v: int) -> void: seen.append("b%d" % v))
	signal_under_test.publish(1)
	equal(seen, ["a1", "b1"] as Array[String], "handlers")


func test_u11_disposed_bag_then_publish_calls_nothing() -> void:
	var signal_under_test := EventSignal.new("t")
	var calls := [0]
	var bag := SubscriptionBag.new()
	bag.add(signal_under_test.subscribe(func(_v: int) -> void: calls[0] += 1))
	bag.dispose()
	signal_under_test.publish(1)
	equal(calls[0], 0, "calls")
	equal(signal_under_test.subscriber_count(), 0, "subscribers")


func test_u11_unsubscribe_during_publish() -> void:
	var signal_under_test := EventSignal.new("t")
	var calls := [0, 0]
	var second: Array[Subscription] = []
	signal_under_test.subscribe(func(_v: int) -> void:
		calls[0] += 1
		second[0].dispose())
	second.append(signal_under_test.subscribe(func(_v: int) -> void: calls[1] += 1))
	signal_under_test.publish(1)
	signal_under_test.publish(2)
	equal(calls, [2, 0], "calls")
	equal(signal_under_test.subscriber_count(), 1, "subscribers")


func test_subscribe_during_publish_waits_for_the_next() -> void:
	var signal_under_test := EventSignal.new("t")
	var late := [0]
	var added := [false]
	signal_under_test.subscribe(func(_v: int) -> void:
		if not added[0]:
			added[0] = true
			signal_under_test.subscribe(func(_w: int) -> void: late[0] += 1))
	signal_under_test.publish(1)
	equal(late[0], 0, "during the first publish")
	signal_under_test.publish(2)
	equal(late[0], 1, "during the second")
	signal_under_test.dispose()


func test_failing_handler_does_not_stop_the_others() -> void:
	expected_errors = 1
	var signal_under_test := EventSignal.new("t")
	var calls := [0]
	signal_under_test.subscribe(func(_v: int) -> void:
		var nothing: Array = []
		nothing[3] = 1)
	signal_under_test.subscribe(func(_v: int) -> void: calls[0] += 1)
	signal_under_test.publish(1)
	equal(calls[0], 1, "the second handler ran")


func test_recursive_publish_stops_at_depth_8_and_logs() -> void:
	var log := RecordingLog.new()
	var signal_under_test := EventSignal.new("loop", log)
	var calls := [0]
	signal_under_test.subscribe(func(v: int) -> void:
		calls[0] += 1
		signal_under_test.publish(v))
	signal_under_test.publish(1)
	equal(calls[0], EventSignal.MAX_DEPTH, "calls")
	equal(log.lines.size(), 1, "one log line")
	check(log.lines[0].contains("loop"), "the log names the signal")
	signal_under_test.dispose()


func test_publish_after_dispose_is_ignored() -> void:
	var signal_under_test := EventSignal.new("t")
	var calls := [0]
	signal_under_test.subscribe(func(_v: int) -> void: calls[0] += 1)
	signal_under_test.dispose()
	signal_under_test.publish(1)
	signal_under_test.subscribe(func(_v: int) -> void: calls[0] += 1)
	signal_under_test.publish(2)
	equal(calls[0], 0, "calls")


func test_observer_sees_name_and_value() -> void:
	var signal_under_test := EventSignal.new("energy")
	var seen: Array = []
	signal_under_test.observer = func(name: String, value: int) -> void: seen.append([name, value])
	signal_under_test.publish(5)
	equal(seen, [["energy", 5]], "observed")
