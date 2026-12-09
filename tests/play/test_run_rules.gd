extends "res://tests/test_case.gd"
## The rules inside a composed run: timers, energy, results and the screens around them.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")


## Drives the same intent on every tick.
class Steady extends IIntentSource:
	var intent := RaftIntent.new()

	func sample(_tick: int) -> RaftIntent:
		return intent

	func reset() -> void:
		pass


func _start(source: IIntentSource, changes: Dictionary = {}) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	var wanted := {&"countdown_seconds": 0.1, &"recovery_seconds": 0.5}
	wanted.merge(changes, true)
	use_fixtures(app, wanted)
	dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return source)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _drive(source: IIntentSource, changes: Dictionary = {}) -> AppRoot:
	var app: AppRoot = await _start(source, changes)
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "play")
	await _until_phase(app, RunPhase.Value.ACTIVE)
	return app


func _until_phase(app: AppRoot, phase: RunPhase.Value) -> void:
	await until(func() -> bool:
		return app.scenes.current_run != null and app.scenes.current_run.phase == phase,
		RunPhase.Value.keys()[phase])


func _ticks(count: int) -> void:
	for index in count:
		await tree.physics_frame


func _cheat(app: AppRoot, label: String) -> void:
	app.get_node(^"RunCheats").call(&"press", label)


func test_thrust_drains_energy_and_rest_refills_it() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	var run := app.scenes.current_run
	source.intent = RaftIntent.new(0.0, true)
	await _ticks(60)
	check(run.energy.value < 95.0, "drained: %s" % run.energy.value)
	check(app.hud.energy_bar.value < 95.0, "shown")
	source.intent = RaftIntent.new()
	var low := run.energy.value
	await _ticks(120)
	check(run.energy.value > low, "refilled")


func test_g03_an_empty_raft_stops_being_pushed_and_the_run_goes_on() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source, {&"energy_start": 5.0, &"min_energy_to_thrust": 5.0,
		&"thrust_drain_per_second": 100.0, &"regen_delay_seconds": 10.0})
	source.intent = RaftIntent.new(0.0, true)
	await _ticks(15)
	equal(app.scenes.current_run.energy.value, 0.0, "empty")
	check(not app.scenes.current_run.motor.granted_thrust, "no push")
	equal(app.scenes.current_run.phase, RunPhase.Value.ACTIVE, "still playing")


func test_a_pause_freezes_the_countdown_the_recovery_and_the_energy() -> void:
	var source := Steady.new()
	var app: AppRoot = await _start(source, {&"countdown_seconds": 0.5})
	await app.flow.play_level_async(FLAT)
	var run := app.scenes.current_run
	await _ticks(5)
	app.hud.pause_button.pressed.emit()
	var left := run.referee.countdown_left_seconds()
	await _ticks(60)
	equal(run.referee.countdown_left_seconds(), left, "countdown frozen")
	app.pause_view.resume_button.pressed.emit()
	await _until_phase(app, RunPhase.Value.ACTIVE)

	source.intent = RaftIntent.new(0.0, true)
	await _ticks(10)
	_cheat(app, "hit")
	await _ticks(3)
	equal(run.phase, RunPhase.Value.RECOVERING, "hit")
	app.lifecycle.app_paused()
	var energy := run.energy.value
	await _ticks(90)
	equal(run.phase, RunPhase.Value.RECOVERING, "recovery frozen while away")
	equal(run.energy.value, energy, "energy unchanged across the pause")
	app.lifecycle.app_resumed()
	app.pause_view.resume_button.pressed.emit()
	await _until_phase(app, RunPhase.Value.ACTIVE)


func test_a_forced_win_shows_one_result_after_the_app_has_it() -> void:
	var app: AppRoot = await _drive(Steady.new())
	var run := app.scenes.current_run
	var seen: Array = []
	# the app subscribed first, so its screen is already up when anyone else hears
	run.bag.add(run.events.run_finished.subscribe(func(_result: RunResult) -> void:
		seen.append(app.router.holds(ScreenId.Value.RESULT))))
	_cheat(app, "win")
	await _ticks(5)
	equal(seen, [true], "once, after the app")
	equal(run.phase, RunPhase.Value.WON, "won")
	equal(app.result_view.title_label.text, "result.won", "says so")
	equal(app.pause.reasons(), [PauseReason.Value.RESULT] as Array[int], "the world is held")
	_cheat(app, "lose")
	await _ticks(3)
	equal(run.phase, RunPhase.Value.WON, "nothing after the end")


func test_no_pause_menu_over_a_result() -> void:
	var app: AppRoot = await _drive(Steady.new())
	_cheat(app, "lose")
	await _ticks(5)
	equal(app.result_view.title_label.text, "result.lost", "lost")
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	check(not app.router.holds(ScreenId.Value.PAUSE), "only the result")
	equal(app.pause.reasons(), [PauseReason.Value.RESULT] as Array[int], "one hold")


func test_retry_after_a_result_starts_from_the_same_state() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	for round in 2:
		source.intent = RaftIntent.new(0.0, true)
		await _ticks(20)
		_cheat(app, "hit")
		await _ticks(40)
		await _until_phase(app, RunPhase.Value.ACTIVE)
		_cheat(app, "win")
		await _ticks(5)
		var old := app.scenes.current_run
		source.intent = RaftIntent.new()
		app.result_view.retry_button.pressed.emit()
		await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "retry %d" % round)
		var run := app.scenes.current_run
		equal(old.events.subscriber_count(), 0, "old run has no listeners")
		equal(run.energy.value, 100.0, "full")
		equal(run.referee.hit_count, 0, "no hits")
		equal(app.hud.tries_label.text, "hud.tries_left 3", "readout reset")
		check(not app.router.holds(ScreenId.Value.RESULT) and not tree.paused, "playing")
		await _until_phase(app, RunPhase.Value.ACTIVE)


func test_home_from_a_result() -> void:
	var app: AppRoot = await _drive(Steady.new())
	_cheat(app, "finish")
	await _ticks(5)
	app.result_view.home_button.pressed.emit()
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	check(not app.router.holds(ScreenId.Value.RESULT) and not app.hud.visible and not tree.paused, "clean")


func test_out_of_bounds_puts_the_raft_back_at_the_start() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	source.intent = RaftIntent.new(0.0, true)
	await _ticks(60)
	source.intent = RaftIntent.new()
	check(app.scenes.current_run.motor.global_position.z < -2.0, "away from the start")
	_cheat(app, "out of bounds")
	await _ticks(4)
	check(app.scenes.current_run.motor.global_position.length() < 0.05, "back")
	equal(app.scenes.current_run.referee.hit_count, 1, "it counts as a hit")


func test_invalid_tuning_gives_a_message_instead_of_a_run() -> void:
	var app: AppRoot = await _start(Steady.new(), {&"energy_max": 0.0})
	expected_errors = 2  # the compose and the load each log it
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.FAILED, "refused")
	equal(app.prompts.showing(), AppFlow.LOAD_FAILED_KEY, "message")


func test_a_run_does_not_change_the_tuning() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	var before := app.scenes.catalogue.level(FLAT).tuning.energy_start
	source.intent = RaftIntent.new(0.0, true)
	await _ticks(20)
	equal(app.scenes.catalogue.level(FLAT).tuning.energy_start, before, "unchanged")


func test_the_dev_panel_holds_the_game_and_gives_it_back() -> void:
	var app: AppRoot = await _drive(Steady.new())
	var cheats: Node = app.get_node(^"RunCheats")
	cheats.toggle.pressed.emit()
	check(tree.paused and app.pause.reasons().has(PauseReason.Value.DEV_TOOL), "held while the panel is open")
	cheats.toggle.pressed.emit()
	check(not tree.paused, "closing the panel lets go")
	cheats.toggle.pressed.emit()
	_cheat(app, "pickup")
	check(not tree.paused, "using a button lets go")
	cheats.toggle.pressed.emit()
	app.hud.pause_button.pressed.emit()
	check(app.pause.reasons().size() == 2, "the player's pause stacks with the panel's")
	await app.flow.go_home_async()
	await until(func() -> bool: return app.pause.reasons().is_empty(), "no hold left behind")
	check(not tree.paused, "the tree runs after leaving the run")
