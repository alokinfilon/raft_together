extends "res://tests/test_case.gd"
## Intent through the running game: sampling, resets, and the on-screen controls.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const ScriptedIntentSource := preload("res://tests/support/scripted_intent_source.gd")

const TICKS := 8


func _start(source: IIntentSource = null) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	use_fixtures(app, {&"countdown_seconds": TICKS / 50.0})
	if source != null:
		dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return source)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _play(source: IIntentSource = null) -> AppRoot:
	var app: AppRoot = await _start(source)
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "play")
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	return app


func _physics_frames(count: int) -> void:
	for index in count:
		await tree.physics_frame


func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	tree.root.push_input(event, true)
	Input.flush_buffered_events()


func _drag(finger: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = to
	tree.root.push_input(event, true)
	Input.flush_buffered_events()


func _centre(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _applied(app: AppRoot) -> RaftIntent:
	await _physics_frames(3)
	return app.scenes.current_run.ticker.applied


func test_one_sample_per_tick_and_none_while_paused() -> void:
	var source := ScriptedIntentSource.new()
	var app: AppRoot = await _play(source)
	await _physics_frames(5)
	var ticker := app.scenes.current_run.ticker
	equal(source.ticks.size(), ticker.tick, "one sample per tick")
	equal(source.ticks, range(1, ticker.tick + 1) as Array[int], "in order")
	app.controls.pause_button.pressed.emit()
	var count := source.ticks.size()
	await _physics_frames(5)
	equal(source.ticks.size(), count, "none while paused")


func test_the_countdown_is_neutral_and_the_table_applies_after_it() -> void:
	var source := ScriptedIntentSource.new()
	for tick in 200:
		source.table[tick] = RaftIntent.new(0.5, true, 3)
	var app: AppRoot = await _start(source)
	await app.flow.play_level_async(FLAT)
	await _physics_frames(2)
	var ticker := app.scenes.current_run.ticker
	equal(app.scenes.current_run.phase, RunPhase.Value.COUNTDOWN, "counting")
	check(not ticker.applied.thrust and ticker.applied.steer == 0.0, "neutral")
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	var applied: RaftIntent = await _applied(app)
	check(applied.thrust and applied.steer == 0.5 and applied.action_serial == 3, "applied")


func test_the_source_is_reset_at_compose_go_pause_and_disposal() -> void:
	var source := ScriptedIntentSource.new()
	var app: AppRoot = await _start(source)
	await app.flow.play_level_async(FLAT)
	var at_compose := source.resets
	check(at_compose >= 1, "compose")
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	equal(source.resets, at_compose + 1, "go")
	app.controls.pause_button.pressed.emit()
	equal(source.resets, at_compose + 2, "pause")
	# disposed directly: going home also takes holds, which reset the source by themselves
	app.scenes.current_run.dispose()
	equal(source.resets, at_compose + 3, "disposal")


func test_without_a_source_a_run_does_not_start() -> void:
	var app: AppRoot = await _start()
	app.scenes.intent = null
	expected_errors = 2  # the compose and the load each log it
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.FAILED, "refused")
	equal(app.flow.state, AppState.Value.MENU, "the menu still works")
	equal(app.menu.message_key(), AppFlow.LOAD_FAILED_KEY, "with a message")


func test_two_fingers_steer_and_thrust_and_a_third_is_ignored() -> void:
	var app: AppRoot = await _play()
	var steer := app.controls.steer
	var thrust := app.controls.thrust
	check(app.controls.visible, "shown in a run")
	_touch(0, _centre(steer), true)
	_drag(0, _centre(steer) + Vector2(SteeringControl.RANGE, 0))
	_touch(1, _centre(thrust), true)
	var both: RaftIntent = await _applied(app)
	check(both.thrust and both.steer == 1.0, "steer %s thrust %s" % [both.steer, both.thrust])
	_touch(2, _centre(steer), true)
	_drag(2, _centre(steer) - Vector2(SteeringControl.RANGE, 0))
	var third: RaftIntent = await _applied(app)
	equal(third.steer, 1.0, "the third finger does not take over")
	_touch(2, _centre(steer), false)
	_touch(0, _centre(steer), false)
	_touch(1, _centre(thrust), false)
	var none: RaftIntent = await _applied(app)
	check(not none.thrust and none.steer == 0.0, "all released")


func test_background_releases_held_thrust_until_a_new_press() -> void:
	var app: AppRoot = await _play()
	_touch(1, _centre(app.controls.thrust), true)
	check((await _applied(app)).thrust, "held")
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	check(not app.controls.thrust.is_held(), "the control let go")
	# a touch under the pause menu does nothing
	_touch(3, _centre(app.controls.thrust), true)
	app.pause_panel.resume_button.pressed.emit()
	check(not (await _applied(app)).thrust, "off after resume")
	_touch(3, _centre(app.controls.thrust), false)
	_touch(1, _centre(app.controls.thrust), false)
	_touch(1, _centre(app.controls.thrust), true)
	check((await _applied(app)).thrust, "a new press works")
	_touch(1, _centre(app.controls.thrust), false)


func test_a_thrust_held_through_a_retry_does_not_carry_over() -> void:
	var app: AppRoot = await _play()
	_touch(1, _centre(app.controls.thrust), true)
	check((await _applied(app)).thrust, "held")
	var old := app.scenes.current_run
	app.controls.pause_button.pressed.emit()
	app.pause_panel.retry_button.pressed.emit()
	await until(func() -> bool:
		var run := app.scenes.current_run
		return run != null and run != old and run.phase == RunPhase.Value.ACTIVE, "the new run")
	var applied: RaftIntent = await _applied(app)
	check(not applied.thrust, "off, with the finger still down")
	check(app.scenes.current_run.motor.speed() < 0.05, "at rest")
	_touch(1, _centre(app.controls.thrust), false)


func test_controls_are_hidden_outside_a_run() -> void:
	var app: AppRoot = await _start()
	check(not app.controls.visible, "menu")
	await app.flow.play_level_async(FLAT)
	check(app.controls.visible, "run")
	await app.flow.go_home_async()
	check(not app.controls.visible, "home again")
