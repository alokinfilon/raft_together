extends "res://tests/test_case.gd"
## U-01 to U-03: the run state machine.

const RecordingLog := preload("res://tests/support/recording_log.gd")

const P := RunPhase.Value
## Every legal move, written out on purpose rather than read from the machine.
const LEGAL := [
	[P.PREPARING, P.COUNTDOWN], [P.PREPARING, P.LEAVING],
	[P.COUNTDOWN, P.ACTIVE], [P.COUNTDOWN, P.LEAVING],
	[P.ACTIVE, P.RECOVERING], [P.ACTIVE, P.WON], [P.ACTIVE, P.LOST], [P.ACTIVE, P.LEAVING],
	[P.RECOVERING, P.ACTIVE], [P.RECOVERING, P.LEAVING],
	[P.WON, P.LEAVING], [P.LOST, P.LEAVING],
]


func test_u01_every_legal_move_succeeds_and_is_published() -> void:
	for pair: Array in LEGAL:
		var events := RunEvents.new(RecordingLog.new())
		var machine := RunStateMachine.new(events, RecordingLog.new())
		machine.phase = pair[0]
		var seen: Array = []
		var subscription := events.phase_changed.subscribe(
			func(change: PhaseChange) -> void: seen.append([change.from, change.to]))
		check(machine.try_move(pair[1]), "%s refused" % [pair])
		equal(machine.phase, pair[1], "phase")
		equal(seen, [[pair[0], pair[1]]], "published once")
		subscription.dispose()
		events.dispose()


func test_u02_every_other_pair_is_refused_and_logged() -> void:
	for from: int in P.values():
		for to: int in P.values():
			if [from, to] in LEGAL:
				continue
			var log := RecordingLog.new()
			var events := RunEvents.new(log)
			var machine := RunStateMachine.new(events, log)
			machine.phase = from as RunPhase.Value
			check(not machine.try_move(to as RunPhase.Value), "%d to %d accepted" % [from, to])
			equal(machine.phase, from, "unchanged")
			equal(log.lines.size(), 1, "logged")
			events.dispose()


func test_u03_actions_run_in_order_and_handlers_cannot_move_at_once() -> void:
	var log := RecordingLog.new()
	var events := RunEvents.new(log)
	var machine := RunStateMachine.new(events, log)
	var order: Array[String] = []
	machine.exit_actions[P.PREPARING] = func() -> void: order.append("exit")
	machine.entry_actions[P.COUNTDOWN] = func() -> void: order.append("entry")
	var nested: Array = []
	events.phase_changed.subscribe(func(_c: PhaseChange) -> void:
		order.append("published")
		nested.append(machine.try_move(P.ACTIVE)))
	check(machine.try_move(P.COUNTDOWN), "moved")
	equal(order, ["exit", "entry", "published"] as Array[String], "order")
	equal(nested, [false], "refused inside the handler")
	equal(machine.phase, P.COUNTDOWN, "still counting down")
	events.dispose()
	equal(events.phase_changed.subscriber_count(), 0, "no subscribers after disposal")


func test_run_ids_differ_and_compare_by_value() -> void:
	var crypto := Crypto.new()
	var bytes := crypto.generate_random_bytes(16)
	var one := RunId.new(bytes)
	check(one.equals(RunId.new(bytes)), "same value")
	check(not one.equals(RunId.new(crypto.generate_random_bytes(16))), "different value")
	equal(one.text().length(), 32, "128 bits")
