extends "res://tests/test_case.gd"
## The hubs in the running game: order, leaks and who is told when.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")

var _log: RecordingLog


func _play(level: String = OBSTACLE) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	_log = RecordingLog.new()
	var log := _log
	dev.wrap(&"log", func(_real: ILog) -> ILog: return log)
	use_fixtures(app, {&"countdown_seconds": 0.1})
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	equal(await app.flow.play_level_async(level), OpStatus.Value.SUCCEEDED, "play")
	return app


func _lines(containing: String) -> int:
	var found := 0
	for line in _log.lines:
		if line.contains(containing):
			found += 1
	return found


func _until_active(app: AppRoot) -> RunScope:
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.ACTIVE, "active")
	return run


func test_the_result_screen_is_up_before_a_second_listener_hears() -> void:
	var app: AppRoot = await _play()
	var run: RunScope = await _until_active(app)
	var seen: Array = []
	run.bag.add(run.events.run_finished.subscribe(func(_result: RunResult) -> void:
		seen.append(app.router.holds(ScreenId.Value.RESULT))))
	run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return not seen.is_empty(), "finished")
	equal(seen, [true], "the app was first")


func test_a_retry_asked_for_by_a_listener_does_no_harm() -> void:
	var app: AppRoot = await _play()
	var run: RunScope = await _until_active(app)
	run.bag.add(run.events.run_finished.subscribe(func(_result: RunResult) -> void:
		app.router.remove(ScreenId.Value.RESULT)
		app.flow.retry_async.call_deferred()))
	run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool:
		var now := app.scenes.current_run
		return now != null and now != run and app.flow.state == AppState.Value.IN_RUN, "a new run")
	check(run.is_disposed(), "the old one is gone")


func test_ten_retries_leave_the_app_listeners_as_they_were() -> void:
	var app: AppRoot = await _play()
	var diagnostics := app.get_node(^"SignalDiagnostics")
	var first: Dictionary = diagnostics.call(&"counts")
	for round in 10:
		await app.flow.retry_async()
	equal(diagnostics.call(&"counts"), first, "unchanged")
	await app.flow.go_home_async()
	await frames(2)
	equal(_lines("at the first menu"), 0, "nothing to report")


func test_a_leaked_listener_is_named_on_the_way_back_to_the_menu() -> void:
	var app: AppRoot = await _play()
	var leak := app.events.pause_changed.subscribe(func(_paused: bool) -> void: pass)
	await app.flow.go_home_async()
	await frames(2)
	equal(_lines("Listeners of pause_changed"), 1, "named")
	equal(_lines("test_event_leaks.gd"), 1, "with who it is")
	leak.dispose()


func test_publications_are_logged_but_not_the_busy_one() -> void:
	var app: AppRoot = await _play()
	var run: RunScope = await _until_active(app)
	run.events.energy_changed.publish(EnergyChange.new(50.0, 100.0))
	run.contacts.report(ContactReport.new(ContactKind.Value.CHECKPOINT, 900, 0.0, 0))
	await until(func() -> bool: return run.referee.checkpoint_index == 0, "passed")
	equal(_lines("checkpoint_reached checkpoint 0"), 1, "a rare one is logged")
	equal(_lines("energy_changed"), 0, "the busy one is not")


func test_the_app_acts_on_leaving_before_anyone_is_told() -> void:
	var app: AppRoot = await _play()
	await _until_active(app)
	var seen: Array = []
	var watch := app.events.lifecycle_changed.subscribe(func(_state: LifecycleState.Value) -> void:
		seen.append(app.pause.is_paused()))
	app.lifecycle.app_paused()
	equal(seen, [true], "already held when told")
	watch.dispose()
	app.lifecycle.app_resumed()


func test_a_memory_warning_during_play_changes_nothing() -> void:
	var app: AppRoot = await _play()
	var run: RunScope = await _until_active(app)
	var energy := run.energy.value
	app.lifecycle.memory_warning()
	equal([run.phase, run.energy.value], [RunPhase.Value.ACTIVE, energy], "carries on")


func test_what_a_hit_tells() -> void:
	var app: AppRoot = await _play()
	var run: RunScope = await _until_active(app)
	var told: Array = []
	run.bag.add(run.events.hazard_hit.subscribe(func(hit: HazardHitInfo) -> void:
		told.append([hit.entity_id, hit.hit_count, hit.energy_delta])))
	run.contacts.report(ContactReport.new(ContactKind.Value.HAZARD, 700, -10.0))
	await until(func() -> bool: return not told.is_empty(), "told")
	equal(told, [[700, 1, -10.0]], "ids and values")
