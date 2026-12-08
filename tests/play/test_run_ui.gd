extends "res://tests/test_case.gd"
## What the player sees during a run: the HUD, the pause menu and the result.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const MemorySaveStore := preload("res://tests/support/memory_save_store.gd")


func _start(level: String = FLAT, tuning: Dictionary = {}, resume: float = 0.0,
		delay: float = 0.0, store: MemorySaveStore = null) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	if store != null:
		(app.dev as DevAccess).wrap(&"save_store", func(_real: ISaveStore) -> ISaveStore: return store)
	var wanted := {&"countdown_seconds": 0.1}
	wanted.merge(tuning, true)
	use_fixtures(app, wanted)
	app.resume_countdown_seconds = resume
	app.result_delay_seconds = delay
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	equal(await app.flow.play_level_async(level), OpStatus.Value.SUCCEEDED, "play")
	return app


func _active(app: AppRoot) -> RunScope:
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.ACTIVE, "active")
	return run


func _physics(count: int) -> void:
	for index in count:
		await tree.physics_frame


func test_the_countdown_shows_the_referees_number_and_stops_with_it() -> void:
	var app: AppRoot = await _start(FLAT, {&"countdown_seconds": 3.0})
	await frames(3)
	equal([app.hud.countdown_label.visible, app.hud.countdown_label.text], [true, "3"], "three")
	app.hud.pause_button.pressed.emit()
	var left := app.scenes.current_run.referee.countdown_left_seconds()
	await _physics(10)
	equal(app.scenes.current_run.referee.countdown_left_seconds(), left, "frozen")
	equal(app.hud.countdown_label.text, "3", "and the number with it")


func test_the_countdown_ends_with_go() -> void:
	var app: AppRoot = await _start(FLAT, {&"countdown_seconds": 0.3})
	await _active(app)
	await frames(2)
	equal([app.hud.countdown_label.visible, app.hud.countdown_label.text], [true, "hud.go"], "go")
	await until(func() -> bool: return not app.hud.countdown_label.visible, "gone")


func test_a_second_finger_can_pause_while_the_first_holds_thrust() -> void:
	var app: AppRoot = await _start()
	await _active(app)
	await frames(2)
	for press: Array in [[0, app.hud.thrust], [1, app.hud.pause_button]]:
		var event := InputEventScreenTouch.new()
		event.index = press[0]
		event.position = (press[1] as Control).get_global_rect().get_center()
		event.pressed = true
		tree.root.push_input(event, true)
		Input.flush_buffered_events()
	check(app.router.holds(ScreenId.Value.PAUSE) and tree.paused, "paused")
	check(not app.hud.thrust.is_held(), "and thrust let go")


func test_low_and_empty_energy_are_said_in_words() -> void:
	var app: AppRoot = await _start()
	var run: RunScope = await _active(app)
	check(app.hud.energy_label.text.begins_with("hud.energy "), app.hud.energy_label.text)
	for row: Array in [[20.0, "hud.energy_low 20"], [0.0, "hud.energy_empty 0"]]:
		run.energy.set_value(row[0])
		run.events.energy_changed.publish(EnergyChange.new(row[0], 100.0))
		equal(app.hud.energy_label.text, row[1], "said")
		equal(app.hud.energy_bar.value, row[0], "and shown")


func test_checkpoints_are_pips_and_a_level_without_any_has_no_row() -> void:
	var app: AppRoot = await _start(OBSTACLE)
	var run: RunScope = await _active(app)
	var count := run.level.checkpoints.size()
	check(count > 0, "the course has checkpoints")
	equal([app.hud.pips.get_child_count(), app.hud.filled_checkpoints()], [count, 0], "none passed")
	run.contacts.report(ContactReport.new(ContactKind.Value.CHECKPOINT, 900, 0.0, 0))
	await until(func() -> bool: return app.hud.filled_checkpoints() == 1, "passed")
	equal(app.hud.toast_label.text, "hud.checkpoint", "with a word")
	app.hud.set_checkpoints(0)
	check(not app.hud.pips.visible, "no empty row")


func test_resume_counts_down_with_the_game_still_held() -> void:
	var app: AppRoot = await _start(FLAT, {}, 0.5)
	var run: RunScope = await _active(app)
	app.hud.pause_button.pressed.emit()
	app.pause_view.resume_button.pressed.emit()
	var tick := run.ticker.tick
	await _physics(5)
	check(app.pause_view.is_counting() and tree.paused, "counting, still paused")
	equal(run.ticker.tick, tick, "no ticks")
	await until(func() -> bool: return not app.router.holds(ScreenId.Value.PAUSE), "resumed")
	check(not tree.paused, "playing")


func test_back_or_leaving_the_app_stops_the_resume_count() -> void:
	var app: AppRoot = await _start(FLAT, {}, 5.0)
	await _active(app)
	app.hud.pause_button.pressed.emit()
	app.pause_view.resume_button.pressed.emit()
	app.lifecycle.back_requested()
	check(app.pause_view.buttons.visible and not app.pause_view.is_counting(), "back")
	app.pause_view.resume_button.pressed.emit()
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	check(app.pause_view.buttons.visible and tree.paused, "leaving")


func test_leaving_a_run_is_asked_once() -> void:
	var app: AppRoot = await _start()
	await _active(app)
	app.hud.pause_button.pressed.emit()
	app.pause_view.home_button.pressed.emit()
	equal(app.prompts.showing(), "confirm.leave_run", "asked")
	app.prompts.answer(false)
	check(app.router.holds(ScreenId.Value.PAUSE) and app.flow.state == AppState.Value.IN_RUN, "stayed")
	leave_run(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	check(app.profile.current.find_level(FLAT) == null, "nothing recorded")


func test_the_result_is_saved_at_once_and_shown_a_moment_later() -> void:
	var app: AppRoot = await _start(FLAT, {}, 0.0, 0.4)
	var run: RunScope = await _active(app)
	run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return run.phase == RunPhase.Value.WON, "won")
	check(app.profile.current.find_level(FLAT) != null and not app.profile.has_changes(), "already saved")
	check(not app.router.holds(ScreenId.Value.RESULT), "not yet shown")
	check(not app.hud.thrust.visible and not app.hud.pause_button.visible, "controls put away")
	app.lifecycle.back_requested()
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	check(not app.router.holds(ScreenId.Value.PAUSE), "a finished run is not paused")
	await until(func() -> bool: return app.router.holds(ScreenId.Value.RESULT), "the result")
	equal(app.result_view.title_label.text, "result.won", "says so")
	check(app.result_view.detail_label.text.contains("result.best"), app.result_view.detail_label.text)
	check(not app.result_view.saved_label.visible and tree.paused, "saved, and holding")


func test_a_result_for_a_run_already_left_is_dropped() -> void:
	var app: AppRoot = await _start(FLAT, {}, 0.0, 0.3)
	var run: RunScope = await _active(app)
	run.referee.force(RunOutcome.Value.LOST)
	await until(func() -> bool: return run.phase == RunPhase.Value.LOST, "lost")
	await app.flow.retry_async()
	await tree.create_timer(0.5).timeout
	check(not app.router.holds(ScreenId.Value.RESULT) and not tree.paused, "the new run is not covered")


func test_back_on_the_result_goes_to_the_menu() -> void:
	var app: AppRoot = await _start()
	var run: RunScope = await _active(app)
	run.referee.force(RunOutcome.Value.LOST)
	await until(func() -> bool: return app.router.holds(ScreenId.Value.RESULT), "the result")
	check(not app.result_view.next_button.visible, "no next after a loss")
	app.lifecycle.back_requested()
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	check(not app.router.holds(ScreenId.Value.RESULT) and not tree.paused, "clean")


func test_a_result_that_cannot_be_saved_says_so() -> void:
	var store := MemorySaveStore.new()
	store.files = {ISaveStore.File.PRIMARY: JsonProfileSerializer.new().encode(1000, 0.0, {})}
	expected_errors = 1
	var app: AppRoot = await _start(FLAT, {}, 0.0, 0.0, store)
	app.prompts.answer(true)  # the notice about the newer save
	if app.router.holds(ScreenId.Value.PAUSE):
		app.pause_view.resume_button.pressed.emit()
	var run: RunScope = await _active(app)
	run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return app.router.holds(ScreenId.Value.RESULT), "the result")
	check(app.result_view.saved_label.visible, "not saved")
