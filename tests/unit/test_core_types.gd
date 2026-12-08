extends "res://tests/test_case.gd"

const ManualClock := preload("res://tests/support/manual_clock.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")


class Stepper extends RefCounted:
	signal frame
	signal release

	func never() -> OpStatus.Value:
		await release
		return OpStatus.Value.SUCCEEDED


func test_time_away_does_not_use_up_a_deadline() -> void:
	var clock := ManualClock.new()
	var stepper := Stepper.new()
	var ended: Array = []
	var wait := func() -> void:
		ended.append(await Deadline.met_async(stepper.never, 1.0, clock, stepper.frame,
			CancelFlag.new(), RecordingLog.new()))
	wait.call()
	clock.advance(60.0)
	stepper.frame.emit()
	equal(ended, [], "a minute away counts as one short frame")
	for step in 4:
		clock.advance(0.2)
		stepper.frame.emit()
	equal(ended, [OpStatus.Value.TIMED_OUT], "frames still add up")
	stepper.release.emit()


class Item extends RefCounted:
	var order: Array
	var name: String

	func _init(list: Array, label: String) -> void:
		order = list
		name = label

	func dispose() -> void:
		order.append(name)


func test_bag_disposes_newest_first_and_only_once() -> void:
	var order: Array = []
	var bag := SubscriptionBag.new()
	bag.add(Item.new(order, "first"))
	bag.add(Item.new(order, "second"))
	bag.dispose()
	bag.dispose()
	equal(order, ["second", "first"], "order")


func test_bag_disposes_an_item_added_late() -> void:
	var order: Array = []
	var bag := SubscriptionBag.new()
	bag.dispose()
	bag.add(Item.new(order, "late"))
	equal(order, ["late"], "disposed at once")


func test_manual_clock_advances_only_when_told() -> void:
	var clock := ManualClock.new()
	var before := clock.since_start()
	equal(clock.since_start(), before, "unchanged")
	clock.advance(2.5)
	equal(clock.since_start(), before + 2.5, "advanced")


func test_system_clock_does_not_go_backwards() -> void:
	var clock := SystemClock.new()
	var first := clock.since_start()
	check(clock.since_start() >= first, "monotonic")
	check(clock.utc_now() > 1_700_000_000.0, "a real date")


func test_sink_filters_by_level() -> void:
	var written := PackedStringArray()
	var sink := EngineLogSink.new(ILog.Level.WARNING, 10,
		func(_level: int, line: String) -> void: written.append(line))
	check(not sink.is_enabled(ILog.Category.BOOT, ILog.Level.INFO), "info disabled")
	sink.write(ILog.Category.BOOT, ILog.Level.INFO, "quiet")
	sink.failure(ILog.Category.SAVE, "write", "disk full")
	equal(written, PackedStringArray(["[SAVE] write: disk full"]), "written")


func test_sink_ring_keeps_the_newest_lines() -> void:
	var sink := EngineLogSink.new(ILog.Level.INFO, 3, func(_level: int, _line: String) -> void: pass)
	for number in 5:
		sink.write(ILog.Category.RUN, ILog.Level.INFO, str(number))
	equal(sink.recent(), PackedStringArray(["[RUN] 2", "[RUN] 3", "[RUN] 4"]), "ring")


func test_diagnostics_buffers_until_a_sink_is_assigned() -> void:
	Diagnostics.reset()
	for number in Diagnostics.EARLY_LIMIT + 4:
		Diagnostics.write(ILog.Category.BOOT, ILog.Level.INFO, str(number))
	var log := RecordingLog.new()
	Diagnostics.assign(log)
	equal(log.lines.size(), Diagnostics.EARLY_LIMIT, "buffer is bounded")
	Diagnostics.write(ILog.Category.BOOT, ILog.Level.INFO, "after")
	equal(log.lines[log.lines.size() - 1], "after", "goes to the sink")
	Diagnostics.reset()
