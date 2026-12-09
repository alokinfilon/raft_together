extends "res://tests/test_case.gd"
## U-10 (pause holds) and the run's lifetime: compose, step, pause, interrupt, dispose.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const PLAY := preload("res://scenes/play.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")
const ScriptedIntentSource := preload("res://tests/support/scripted_intent_source.gd")

const TICKS := 10


func _start_in_menu() -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	use_fixtures(app, {&"countdown_seconds": TICKS / 50.0})
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _start_in_run() -> AppRoot:
	var app: AppRoot = await _start_in_menu()
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "play")
	return app


func _active(app: AppRoot) -> void:
	await until(func() -> bool:
		return app.scenes.current_run != null and app.scenes.current_run.phase == RunPhase.Value.ACTIVE,
		"an active run")


func _physics_frames(count: int) -> void:
	for index in count:
		await tree.physics_frame


func test_u10_paused_until_the_last_hold_goes_in_any_order() -> void:
	var log := RecordingLog.new()
	var events := AppEvents.new(log)
	var changes: Array = []
	var subscription := events.pause_changed.subscribe(func(paused: bool) -> void: changes.append(paused))
	var service := PauseService.new(tree, events, log)
	var menu := service.acquire(PauseReason.Value.USER_MENU)
	var loading := service.acquire(PauseReason.Value.LOADING)
	check(tree.paused and AudioServer.is_bus_mute(0), "paused and muted")
	menu.dispose()
	menu.dispose()
	check(service.is_paused(), "one hold left")
	loading.dispose()
	check(not tree.paused and not AudioServer.is_bus_mute(0), "running again")
	equal(changes, [true, false], "announced on change only")
	service.acquire(PauseReason.Value.DEV_TOOL)
	service.dispose()
	check(not tree.paused, "dispose releases everything")
	subscription.dispose()
	events.dispose()


func test_play_composes_a_run_that_becomes_active() -> void:
	var app: AppRoot = await _start_in_run()
	var run := app.scenes.current_run
	equal(run.phase, RunPhase.Value.COUNTDOWN, "counting down")
	check(not tree.paused, "loading hold released")
	await _active(app)
	check(run.ticker.tick >= TICKS, "ticks counted")
	check(app.policy.keeps_screen_on, "screen stays on while playing")
	check(run.motor.is_constructed(), "the raft is ready")


func test_pause_freezes_the_tick_and_resume_continues() -> void:
	var app: AppRoot = await _start_in_run()
	await _active(app)
	app.hud.pause_button.pressed.emit()
	check(app.router.holds(ScreenId.Value.PAUSE) and tree.paused, "paused")
	check(not app.policy.keeps_screen_on, "screen may sleep")
	var tick := app.scenes.current_run.ticker.tick
	await _physics_frames(10)
	equal(app.scenes.current_run.ticker.tick, tick, "frozen")
	app.pause_view.resume_button.pressed.emit()
	check(not tree.paused, "running")
	await _physics_frames(3)
	var after := app.scenes.current_run.ticker.tick
	check(after > tick and after <= tick + 5, "continues without a jump, %d to %d" % [tick, after])


func test_ten_retries_leave_one_run_and_the_same_subscribers() -> void:
	var app: AppRoot = await _start_in_run()
	var subscribers := app.events.subscriber_count()
	var previous := app.scenes.current_run
	for index in 10:
		app.hud.pause_button.pressed.emit()
		app.pause_view.retry_button.pressed.emit()
		app.pause_view.retry_button.pressed.emit()  # a double tap composes once
		await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "retry %d" % index)
		var run := app.scenes.current_run
		check(previous.is_disposed() and previous.phase == RunPhase.Value.LEAVING, "old run gone %d" % index)
		check(not run.run_id.equals(previous.run_id), "new id %d" % index)
		await frames(1)
		var play := app.world.get_node(^"Play")
		equal(play.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("RunRoot")).size(), 1, "one run root %d" % index)
		equal(app.events.subscriber_count(), subscribers, "subscribers %d" % index)
		previous = run
	check(not tree.paused and not app.router.holds(ScreenId.Value.PAUSE), "playing")


func test_home_disposes_the_run() -> void:
	var app: AppRoot = await _start_in_run()
	var run := app.scenes.current_run
	app.hud.pause_button.pressed.emit()
	leave_run(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	await frames(2)
	check(run.is_disposed() and app.scenes.current_run == null, "disposed")
	equal(run.events.phase_changed.subscriber_count(), 0, "no subscribers")
	equal(app.world.get_child_count(), 0, "nothing left")
	check(not tree.paused, "not paused")


func test_background_then_resume_shows_the_pause_menu_without_an_unpaused_moment() -> void:
	var app: AppRoot = await _start_in_run()
	await _active(app)
	var changes: Array = []
	var subscription := app.events.pause_changed.subscribe(func(paused: bool) -> void: changes.append(paused))
	var seen: Array = []
	var lifecycle_subscription := app.events.lifecycle_changed.subscribe(
		func(state: LifecycleState.Value) -> void: seen.append(state))
	# Android's order, with every notification repeated
	for notify: Callable in [app.lifecycle.focus_lost, app.lifecycle.app_paused, app.lifecycle.app_paused,
			app.lifecycle.app_resumed, app.lifecycle.app_resumed, app.lifecycle.focus_gained]:
		notify.call()
	equal(changes, [true], "never unpaused in between")
	check(app.router.holds(ScreenId.Value.PAUSE), "pause menu shown")
	equal(app.pause.reasons(), [PauseReason.Value.USER_MENU] as Array[int], "only the menu holds")
	equal(seen, [LifecycleState.Value.INTERRUPTED, LifecycleState.Value.BACKGROUND,
		LifecycleState.Value.FOREGROUND], "duplicates reduced")
	subscription.dispose()
	lifecycle_subscription.dispose()


func test_other_order_of_notifications_releases_everything() -> void:
	var app: AppRoot = await _start_in_menu()
	app.lifecycle.app_paused()
	app.lifecycle.focus_lost()
	app.lifecycle.focus_gained()
	app.lifecycle.app_resumed()
	check(not tree.paused, "no hold left")
	check(not app.router.holds(ScreenId.Value.PAUSE), "no pause menu outside a run")


func test_background_while_loading_opens_the_run_paused() -> void:
	var app: AppRoot = await _start_in_menu()
	tap_play(app)
	app.lifecycle.app_paused()
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "the run")
	check(tree.paused, "paused")
	var tick := app.scenes.current_run.ticker.tick
	await _physics_frames(5)
	equal(app.scenes.current_run.ticker.tick, tick, "no ticks while away")
	app.lifecycle.app_resumed()
	check(tree.paused and app.router.holds(ScreenId.Value.PAUSE), "waits in the pause menu")


func test_returning_before_the_load_ends_still_opens_the_run_paused() -> void:
	var app: AppRoot = await _start_in_menu()
	tap_play(app)
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	equal(app.flow.state, AppState.Value.LOADING_LEVEL, "still loading")
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "the run")
	check(tree.paused and app.router.holds(ScreenId.Value.PAUSE), "waits in the pause menu")


func test_escape_cancels_a_load() -> void:
	var app: AppRoot = await _start_in_menu()
	tap_play(app)
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	app.get_viewport().push_input(escape)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	check(not tree.paused and app.scenes.current_run == null, "nothing left behind")


func test_back_gesture_opens_and_closes_the_pause_menu() -> void:
	var app: AppRoot = await _start_in_menu()
	app.lifecycle.back_requested()
	check(not app.router.holds(ScreenId.Value.PAUSE), "no pause menu outside a run")
	app.lifecycle.back_requested()  # answers the question about closing
	await app.flow.play_level_async(FLAT)
	app.lifecycle.back_requested()
	check(app.router.holds(ScreenId.Value.PAUSE), "opened")
	app.lifecycle.back_requested()
	check(not app.router.holds(ScreenId.Value.PAUSE) and not tree.paused, "closed")


func test_quit_in_the_middle_of_a_run_is_clean() -> void:
	var app: AppRoot = await _start_in_run()
	var run := app.scenes.current_run
	app.hud.pause_button.pressed.emit()
	app.queue_free()
	await frames(3)
	check(run.is_disposed(), "run disposed")
	check(not tree.paused, "not left paused")


func _request(play: Node) -> RunRequest:
	var level := (load(FIXTURES) as GameCatalogue).level(FLAT)
	var request := RunRequest.new(level, ScriptedIntentSource.new())
	request.anchor = play.get_node(^"PlaySceneAnchor") as PlaySceneAnchor
	request.level_prefab = level.prefab
	return request


func test_a_cancelled_compose_leaves_nothing() -> void:
	var play := PLAY.instantiate()
	spawned.append(play)
	tree.root.add_child(play)
	var log := RecordingLog.new()
	var app_events := AppEvents.new(log)
	var composer := RunComposer.new(app_events, tree.process_frame, log)
	var cancel := CancelFlag.new()
	var children := play.get_child_count()
	var results: Array = []
	var compose := func() -> void:
		results.append(await composer.compose_async(_request(play), play, cancel))
	compose.call()
	cancel.cancel()
	await until(func() -> bool: return results.size() == 1, "one result")
	await frames(2)
	equal(results[0].status, OpStatus.Value.CANCELLED, "cancelled")
	check(results[0].scope == null, "no scope")
	equal(play.get_child_count(), children, "no objects left")
	equal(play.get_node(^"LevelSlot").get_child_count(), 0, "no level or raft left")
	check(not (play.get_node(^"PlayCamera") as FollowCamera).is_bound(), "camera released")
	equal(app_events.subscriber_count(), 0, "no subscribers left")
	app_events.dispose()


func test_development_readout_shows_the_run() -> void:
	var app: AppRoot = await _start_in_run()
	var readout := app.get_node(^"RunStateReadout")
	readout.refresh()
	check((readout.text as String).begins_with("COUNTDOWN") or (readout.text as String).begins_with("ACTIVE"),
		"shows the phase: " + readout.text)


func test_a_failing_release_does_not_stop_run_disposal() -> void:
	var log := RecordingLog.new()
	var events := RunEvents.new(log)
	var scope := RunScope.new(RunId.new(PackedByteArray([1])), events, RunStateMachine.new(events, log))
	var released: Array = []
	scope.own(func() -> void: released.append("first"))
	scope.own(func() -> void:
		var nothing: Array = []
		nothing[1] = 0)
	expected_errors = 1
	scope.dispose()
	scope.dispose()
	equal(released, ["first"], "the others still ran, once")
	equal(scope.phase, RunPhase.Value.LEAVING, "left")


func test_the_countdown_does_not_advance_while_the_app_is_away() -> void:
	var app: AppRoot = await _start_in_run()
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.COUNTDOWN, "the countdown")
	await _physics_frames(2)
	app.lifecycle.focus_lost()
	app.lifecycle.app_paused()
	var left := run.referee.countdown_left_seconds()
	await _physics_frames(TICKS * 2)
	equal(run.referee.countdown_left_seconds(), left, "nothing counted while away")
	equal(run.phase, RunPhase.Value.COUNTDOWN, "still counting down")
	app.lifecycle.app_resumed()
	app.lifecycle.focus_gained()
	check(app.router.holds(ScreenId.Value.PAUSE), "back on the pause menu, not mid-countdown")
