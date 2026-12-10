extends "res://tests/test_case.gd"
## U-04 to U-09: the rules of a run, with no scene.

const RecordingLog := preload("res://tests/support/recording_log.gd")

const DT := 1.0 / 60.0


## A referee with everything it needs, and a record of what it announced.
class Game extends RefCounted:
	var rules: RunRules
	var energy: EnergyModel
	var events: RunEvents
	var machine: RunStateMachine
	var referee: RunReferee
	var results: Array[RunResult] = []
	var energy_events: Array[float] = []
	var hits: Array[int] = []
	var checkpoints: Array[int] = []
	var pickups: Array[int] = []
	var tick := 0
	var applied := RaftIntent.new()

	func _init(values: RunRules, observed: bool = true) -> void:
		var log := RecordingLog.new()
		rules = values
		energy = EnergyModel.new(values)
		events = RunEvents.new(log)
		machine = RunStateMachine.new(events, log)
		referee = RunReferee.new(values, energy, machine, events, RunId.new(PackedByteArray([7])), "level.test", log)
		if observed:
			events.run_finished.subscribe(func(result: RunResult) -> void: results.append(result))
			events.energy_changed.subscribe(func(change: EnergyChange) -> void: energy_events.append(change.value))
			events.hazard_hit.subscribe(func(info: HazardHitInfo) -> void: hits.append(info.hit_count))
			events.checkpoint_reached.subscribe(func(info: CheckpointInfo) -> void: checkpoints.append(info.index))
			events.pickup_collected.subscribe(func(info: PickupInfo) -> void: pickups.append(info.entity_id))
		machine.try_move(RunPhase.Value.COUNTDOWN)

	func step(count: int = 1, wanted: RaftIntent = RaftIntent.new()) -> void:
		for index in count:
			tick += 1
			applied = referee.gate(wanted)
			referee.step(tick, DT, applied)

	func start() -> Game:
		while machine.phase == RunPhase.Value.COUNTDOWN:
			step()
		return self

	func send(kind: ContactKind.Value, entity: int = 1, amount: float = 0.0, checkpoint: int = -1) -> void:
		referee.report(ContactReport.new(kind, entity, amount, checkpoint))

	func phase() -> RunPhase.Value:
		return machine.phase


func _rules() -> RunRules:
	var rules := RunRules.new()
	rules.countdown_seconds = 0.1
	rules.recovery_seconds = 0.1
	return rules


func _game(rules: RunRules = null) -> Game:
	return Game.new(rules if rules != null else _rules()).start()


func test_the_countdown_lasts_its_ticks_and_ignores_reports() -> void:
	var game := Game.new(_rules())
	game.send(ContactKind.Value.FINISH)
	game.step(5, RaftIntent.new(1.0, true, 4))
	equal(game.phase(), RunPhase.Value.COUNTDOWN, "still counting after 5")
	check(not game.applied.thrust and game.applied.steer == 0.0 and game.applied.action_serial == 4, "neutral")
	game.step()
	equal(game.phase(), RunPhase.Value.ACTIVE, "active on the 6th")
	game.step()
	equal(game.phase(), RunPhase.Value.ACTIVE, "the finish from the countdown was dropped")


func test_gate_allows_what_the_phase_allows() -> void:
	var game := Game.new(_rules())
	var raw := RaftIntent.new(-0.5, true, 9)
	var counting := game.referee.gate(raw)
	check(counting.steer == 0.0 and not counting.thrust, "countdown")
	game.start()
	var active := game.referee.gate(raw)
	check(active.steer == -0.5 and active.thrust, "active")
	game.send(ContactKind.Value.HAZARD)
	game.step()
	var recovering := game.referee.gate(raw)
	check(recovering.steer == -0.5 and not recovering.thrust, "recovering steers only")
	game.step(6)
	game.send(ContactKind.Value.FINISH)
	game.step()
	var over := game.referee.gate(raw)
	check(over.steer == 0.0 and not over.thrust and over.action_serial == 9, "finished")


func test_u04_energy_never_goes_below_zero_and_thrust_is_refused() -> void:
	var rules := _rules()
	rules.energy_start = 1.0
	rules.energy_max = 100.0
	rules.min_energy_to_thrust = 1.0
	rules.thrust_drain_per_second = 600.0
	rules.regen_delay_seconds = 1.0
	var game := _game(rules)
	var raw := RaftIntent.new(0.0, true)
	game.step(1, raw)
	equal(game.energy.value, 0.0, "clamped")
	check(not game.energy.can_thrust(), "cannot thrust")
	game.step(1, raw)
	check(not game.applied.thrust, "refused")
	game.step(200, raw)
	check(game.energy.value >= 0.0, "never negative")
	equal(game.phase(), RunPhase.Value.ACTIVE, "empty does not end the run")


func test_u04_after_empty_thrust_waits_for_the_minimum() -> void:
	var rules := _rules()
	rules.min_energy_to_thrust = 10.0
	var energy := EnergyModel.new(rules)
	energy.set_value(5.0)
	check(energy.can_thrust(), "above zero and never ran out")
	energy.set_value(0.0)
	energy.set_value(9.0)
	check(not energy.can_thrust(), "still waiting")
	energy.set_value(10.0)
	check(energy.can_thrust(), "back")
	energy.set_value(NAN)
	equal(energy.value, 10.0, "not a number is ignored")


func test_u05_refill_waits_then_clamps_with_one_event_per_visible_change() -> void:
	var rules := _rules()
	rules.energy_start = 99.0
	rules.passive_regen_per_second = 30.0
	rules.regen_delay_seconds = 0.5
	rules.thrust_drain_per_second = 60.0
	var game := _game(rules)
	game.step(1, RaftIntent.new(0.0, true))
	equal(game.energy_events.size(), 1, "one drop shown")
	game.step(29)
	equal(game.energy.value, 98.0, "nothing during the delay")
	game.step(200)
	equal(game.energy.value, 100.0, "clamped")
	equal(game.energy_events.size(), 3, "98, 99, 100")
	game.step(60)
	equal(game.energy_events.size(), 3, "full and idle announces nothing")


func test_u06_a_finish_and_a_losing_hit_in_one_tick_follow_the_rule() -> void:
	for win_first: bool in [true, false]:
		var rules := _rules()
		rules.attempt_limit = 1
		rules.win_beats_fail = win_first
		var game := _game(rules)
		game.send(ContactKind.Value.FINISH, 2)
		game.send(ContactKind.Value.HAZARD, 3)
		game.step()
		var expected := RunPhase.Value.WON if win_first else RunPhase.Value.LOST
		equal(game.phase(), expected, "win_beats_fail %s" % win_first)
		equal(game.results.size(), 1, "one result")


func test_u06_the_order_of_arrival_does_not_matter() -> void:
	var outcomes: Array = []
	for reversed: bool in [false, true]:
		var game := _game()
		var kinds := [ContactKind.Value.PICKUP, ContactKind.Value.HAZARD, ContactKind.Value.CHECKPOINT]
		if reversed:
			kinds.reverse()
		for kind: ContactKind.Value in kinds:
			game.send(kind, 5, -3.0, 0)
		game.step()
		outcomes.append([game.energy.value, game.phase(), game.hits, game.pickups, game.checkpoints])
	equal(outcomes[0], outcomes[1], "same result")


func test_u07_one_result_whatever_follows() -> void:
	var game := _game()
	game.send(ContactKind.Value.FINISH, 1)
	game.send(ContactKind.Value.FINISH, 2)
	game.step()
	game.send(ContactKind.Value.FINISH, 3)
	game.send(ContactKind.Value.HAZARD, 4)
	check(not game.referee.force(RunOutcome.Value.LOST), "no force after the end")
	game.step(3)
	equal(game.results.size(), 1, "one")
	equal(game.phase(), RunPhase.Value.WON, "still won")


func test_u07_nothing_changes_after_losing() -> void:
	var game := _game()
	check(game.referee.force(RunOutcome.Value.LOST), "accepted while active")
	game.step()
	game.send(ContactKind.Value.FINISH)
	game.step(3)
	equal(game.phase(), RunPhase.Value.LOST, "lost")
	equal(game.results.size(), 1, "one")
	equal(game.results[0].outcome, RunOutcome.Value.LOST, "says lost")


func test_u08_the_third_hit_of_three_loses_and_zero_means_unlimited() -> void:
	for limit: int in [3, 0]:
		var rules := _rules()
		rules.attempt_limit = limit
		var game := _game(rules)
		for number in 3:
			game.send(ContactKind.Value.HAZARD, number)
			game.step()
			if number < 2 or limit == 0:
				equal(game.phase(), RunPhase.Value.RECOVERING, "recovering %d, limit %d" % [number, limit])
				game.step(6)
				equal(game.phase(), RunPhase.Value.ACTIVE, "back %d" % number)
		equal(game.phase(), RunPhase.Value.LOST if limit == 3 else RunPhase.Value.ACTIVE, "limit %d" % limit)
		equal(game.hits, [1, 2, 3] as Array[int], "three hits")


func test_hits_while_recovering_and_twice_in_a_tick_count_once() -> void:
	var rules := _rules()
	rules.passive_regen_per_second = 0.0
	var game := _game(rules)
	game.send(ContactKind.Value.HAZARD, 1, -10.0)
	game.send(ContactKind.Value.HAZARD, 2, -10.0)
	game.step()
	game.send(ContactKind.Value.HAZARD, 3, -10.0)
	game.step()
	equal(game.referee.hit_count, 1, "one hit")
	equal(game.energy.value, 90.0, "one cost")


func test_out_of_bounds_asks_for_a_respawn_once() -> void:
	var game := _game()
	equal(game.referee.take_respawn(), RunReferee.NO_RESPAWN, "none")
	game.send(ContactKind.Value.OUT_OF_BOUNDS)
	game.step()
	equal(game.referee.take_respawn(), -1, "to the start")
	equal(game.referee.take_respawn(), RunReferee.NO_RESPAWN, "once")
	game.send(ContactKind.Value.OUT_OF_BOUNDS)
	game.step()
	equal(game.referee.take_respawn(), -1, "respawns while recovering")
	equal(game.referee.hit_count, 1, "without counting")


func test_a_blast_respawns_without_using_a_try() -> void:
	var game := _game()
	for index in 5:
		game.send(ContactKind.Value.BLAST, 1)
		game.step()
		equal(game.referee.take_respawn(), -1, "to the start")
		while game.phase() == RunPhase.Value.RECOVERING:
			game.step()
	equal(game.referee.hit_count, 0, "no try used")
	equal(game.hits.size(), 5, "each one is announced")
	equal(game.phase(), RunPhase.Value.ACTIVE, "still playing")


func test_u09_only_forward_checkpoints_count() -> void:
	var game := _game()
	for index: int in [1, 1, 0, 3, 2]:
		game.send(ContactKind.Value.CHECKPOINT, index, 0.0, index)
		game.step()
	equal(game.checkpoints, [1, 3] as Array[int], "forward only, once each")
	equal(game.referee.checkpoint_index, 3, "latest")


func test_a_pickup_is_given_once() -> void:
	var rules := _rules()
	rules.energy_start = 50.0
	rules.passive_regen_per_second = 0.0
	var game := _game(rules)
	game.send(ContactKind.Value.PICKUP, 4, 25.0)
	game.send(ContactKind.Value.PICKUP, 4, 25.0)
	game.step()
	game.send(ContactKind.Value.PICKUP, 4, 25.0)
	game.step()
	equal(game.energy.value, 75.0, "once")
	equal(game.referee.pickup_count, 1, "counted once")


func test_a_finish_while_recovering_wins_one_tick_after_the_return() -> void:
	var game := _game()
	game.send(ContactKind.Value.HAZARD)
	game.step()
	game.send(ContactKind.Value.FINISH)
	game.step(5)
	equal(game.phase(), RunPhase.Value.RECOVERING, "still recovering")
	game.step()
	equal(game.phase(), RunPhase.Value.ACTIVE, "active first")
	check(game.results.is_empty(), "no result yet")
	game.step()
	equal(game.phase(), RunPhase.Value.WON, "then won")


func test_force_is_refused_outside_active() -> void:
	var game := Game.new(_rules())
	check(not game.referee.force(RunOutcome.Value.WON), "countdown")


func test_empty_energy_can_end_the_run_if_the_rules_say_so() -> void:
	var rules := _rules()
	rules.empty_energy_ends_run = true
	rules.energy_start = 1.0
	rules.min_energy_to_thrust = 0.0
	rules.thrust_drain_per_second = 600.0
	var game := _game(rules)
	game.step(1, RaftIntent.new(0.0, true))
	equal(game.phase(), RunPhase.Value.LOST, "lost")


func test_the_result_is_the_same_with_nobody_watching() -> void:
	var seen: Array = []
	for observed: bool in [true, false]:
		var game := Game.new(_rules(), observed).start()
		game.send(ContactKind.Value.HAZARD, 1, -10.0)
		game.step(8, RaftIntent.new(0.0, true))
		game.send(ContactKind.Value.PICKUP, 2, 5.0)
		game.send(ContactKind.Value.FINISH, 3)
		game.step()
		var result := game.referee.result
		seen.append([result.outcome, result.ticks, result.hit_count, result.pickup_count,
			result.checkpoint_index, result.level_id, result.run_id.text(), game.energy.value])
	equal(seen[0], seen[1], "identical")
	equal(seen[0][1], 9, "ticks of play, countdown not counted")


func test_invalid_rules_are_named() -> void:
	equal(RunRules.new().problems(), PackedStringArray(), "the defaults are fine")
	var rules := RunRules.new()
	rules.energy_start = 200.0
	rules.thrust_drain_per_second = -1.0
	rules.attempt_limit = -1
	equal(rules.problems().size(), 3, str(rules.problems()))
