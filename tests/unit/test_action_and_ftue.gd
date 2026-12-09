extends "res://tests/test_case.gd"
## Action boost cooldown/energy rules and FTUE milestone recording.

const RecordingLog := preload("res://tests/support/recording_log.gd")


func test_action_boost_requires_active_energy_and_respects_cooldown() -> void:
	var log := RecordingLog.new()
	var rules := RunRules.new()
	rules.countdown_seconds = 0.05
	var energy := EnergyModel.new(rules)
	var events := RunEvents.new(log)
	var machine := RunStateMachine.new(events, log)
	var referee := RunReferee.new(rules, energy, machine, events,
		RunId.new(PackedByteArray([1, 2, 3, 4])), "level.test", log)
	var fired: Array[int] = []
	var sub := events.action_used.subscribe(func(tick: int) -> void: fired.append(tick))

	machine.try_move(RunPhase.Value.COUNTDOWN)
	referee.step(1, 0.06, RaftIntent.new(0.0, false, 1))
	equal(machine.phase, RunPhase.Value.ACTIVE, "active")
	equal(fired.size(), 0, "countdown serial ignored")

	# Pressing action in ACTIVE fires and costs 20 energy
	referee.step(2, 0.02, RaftIntent.new(0.0, false, 2))
	check(referee.take_action(), "action pending")
	check(not referee.take_action(), "consumed once")
	equal(fired, [2], "action_used published")
	equal(energy.value, 80.0, "20 energy spent")

	# Pressing again immediately is blocked by cooldown
	referee.step(3, 0.02, RaftIntent.new(0.0, false, 3))
	check(not referee.take_action(), "blocked by cooldown")
	equal(fired, [2], "not published again")

	# Wait out cooldown (2.0s) and fire again
	for i in 105:
		referee.step(4 + i, 0.02, RaftIntent.new(0.0, false, 3))
	referee.step(200, 0.02, RaftIntent.new(0.0, false, 4))
	check(referee.take_action(), "fires after cooldown")
	equal(fired, [2, 200], "published second time")

	# Wait out cooldown, then set energy below ACTION_COST and verify refusal
	for i in 105:
		referee.step(201 + i, 0.02, RaftIntent.new(0.0, false, 4))
	energy.set_value(10.0)
	referee.step(400, 0.02, RaftIntent.new(0.0, false, 5))
	check(not referee.take_action(), "refused when energy < 20")

	sub.dispose()
	events.dispose()


func test_ftue_milestone_is_recorded_on_first_run_result() -> void:
	var profile := PlayerProfile.new()
	check(not profile.has_milestone(Milestones.FTUE_SEEN), "not seen initially")
	var result := RunResult.new()
	result.run_id = RunId.new(PackedByteArray([5, 6, 7, 8]))
	result.level_id = "level.test"
	result.outcome = RunOutcome.Value.WON
	result.seconds = 12.5
	check(profile.apply_run(result), "applied")
	check(profile.has_milestone(Milestones.FTUE_SEEN), "ftue marked on first result")
