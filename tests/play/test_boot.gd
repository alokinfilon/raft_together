extends "res://tests/test_case.gd"
## Boot and scene flow with the real composition root. Any engine error fails a test.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const Doubles := preload("res://tests/support/doubles.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")


func _start(prepare: Callable = Callable()) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	use_fixtures(app)
	if prepare.is_valid():
		prepare.call(app.dev)
	spawned.append(app)
	tree.root.add_child(app)
	return app


func _quick(config: BuildConfig, property: String) -> BuildConfig:
	var copy := config.duplicate() as BuildConfig
	copy.set(property, 0.2)
	return copy


func _in_state(app: AppRoot, state: AppState.Value) -> void:
	await until(func() -> bool: return app.flow.state == state, "state " + AppState.Value.keys()[state])


func test_g01_boot_reaches_the_menu() -> void:
	var app := _start()
	await _in_state(app, AppState.Value.MENU)
	var names: Array = app.boot.records.map(func(r: Dictionary) -> String: return r.name)
	equal(names, ["diagnostics", "platform", "settings", "profile", "audio and catalogue",
		"input", "shell UI", "consent", "optional services"], "stage order")
	check(app.boot.records.all(func(r: Dictionary) -> bool: return r.status == OpStatus.Value.SUCCEEDED), "all succeeded")
	check(app.menu.is_menu_visible(), "menu visible")
	check(not app.error_panel.visible, "no error panel")
	equal(app.menu.play_button.text, "menu.play", "text is asked for by key")


func test_g14_hanging_optional_service_falls_back() -> void:
	var reporter := Doubles.HangingCrashReporter.new()
	var consent := ConsentService.new()
	consent.set_allowed(ConsentCategory.Value.CRASH_REPORTING, true)
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"consent", func(_c: IConsentService) -> IConsentService: return consent)
		dev.wrap(&"crash_reporter", func(_r: ICrashReporter) -> ICrashReporter: return reporter)
		dev.wrap(&"build_config", _quick.bind("adapter")))
	await _in_state(app, AppState.Value.MENU)
	equal(reporter.starts, 1, "started once")
	check(app.crash_reporter is NullCrashReporter, "fallback in use")


func test_g14_broken_optional_service_falls_back() -> void:
	expected_errors = 1
	var consent := ConsentService.new()
	consent.set_allowed(ConsentCategory.Value.CRASH_REPORTING, true)
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"consent", func(_c: IConsentService) -> IConsentService: return consent)
		dev.wrap(&"crash_reporter", func(_r: ICrashReporter) -> ICrashReporter: return Doubles.BrokenCrashReporter.new())
		dev.wrap(&"build_config", _quick.bind("adapter")))
	await _in_state(app, AppState.Value.MENU)
	check(app.crash_reporter is NullCrashReporter, "fallback in use")


func test_g15_without_consent_nothing_starts_or_is_sent() -> void:
	var reporter := Doubles.HangingCrashReporter.new()
	var spy := Doubles.SpyAnalytics.new()
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"crash_reporter", func(_r: ICrashReporter) -> ICrashReporter: return reporter)
		dev.wrap(&"analytics", func(_a: IAnalytics) -> IAnalytics: return spy))
	await _in_state(app, AppState.Value.MENU)
	equal(reporter.starts, 0, "reporter not started")
	equal(spy.tracked.size(), 0, "nothing sent")


func test_g15_with_consent_the_event_arrives() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var consent := ConsentService.new()
	consent.set_allowed(ConsentCategory.Value.ANALYTICS, true)
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"consent", func(_c: IConsentService) -> IConsentService: return consent)
		dev.wrap(&"analytics", func(_a: IAnalytics) -> IAnalytics: return spy))
	await _in_state(app, AppState.Value.MENU)
	equal(spy.tracked, [AnalyticsEvent.Kind.APP_READY] as Array[int], "app ready")


func test_required_stage_failure_shows_the_panel_and_retry_works() -> void:
	var log := RecordingLog.new()
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"log", func(_l: ILog) -> ILog: return log)
		dev.wrap(&"text_source", func(_t: ITextSource) -> ITextSource: return Doubles.FailingOnceTextSource.new()))
	await until(func() -> bool: return app.error_panel.visible, "the error panel")
	equal(app.flow.state, AppState.Value.BOOTING, "still booting")
	app.error_panel.retry_button.pressed.emit()
	await _in_state(app, AppState.Value.MENU)
	check(not app.error_panel.visible, "panel gone")


func test_menu_to_play_and_back() -> void:
	var app := _start()
	await _in_state(app, AppState.Value.MENU)
	app.menu.play_button.pressed.emit()
	check(app.overlay.visible, "cover shown at once")
	await _in_state(app, AppState.Value.IN_RUN)
	equal(app.world.get_child_count(), 1, "play loaded")
	check(not app.shell_camera.current, "the play camera has the view")
	check(not app.overlay.visible, "cover gone")
	app.controls.pause_button.pressed.emit()
	app.pause_panel.home_button.pressed.emit()
	await _in_state(app, AppState.Value.MENU)
	await frames(2)
	equal(app.world.get_child_count(), 0, "play unloaded")
	check(app.shell_camera.current, "shell camera back")
	equal(app.menu.message_key(), "", "no message")


func test_double_tap_starts_one_load() -> void:
	var counting: Array = []
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"scene_loader", func(real: SceneLoader) -> SceneLoader:
			counting.append(Doubles.CountingLoader.new(real))
			return counting[0]))
	await _in_state(app, AppState.Value.MENU)
	app.menu.play_button.pressed.emit()
	app.menu.play_button.pressed.emit()
	await _in_state(app, AppState.Value.IN_RUN)
	equal(counting[0].loads, 1, "one load")


func test_load_that_never_finishes_returns_to_the_menu_and_is_discarded() -> void:
	var loader := Doubles.ManualLoader.new()
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"scene_loader", func(_l: SceneLoader) -> SceneLoader: return loader)
		dev.wrap(&"build_config", _quick.bind("scene_load")))
	await _in_state(app, AppState.Value.MENU)
	expected_errors = 1  # the failed load is logged as an error
	app.menu.play_button.pressed.emit()
	await _in_state(app, AppState.Value.MENU)
	equal(app.menu.message_key(), AppFlow.LOAD_FAILED_KEY, "message")
	var unloads := loader.unloads
	loader.finish.emit()
	await frames(2)
	check(loader.unloads > unloads and not loader.loaded, "the late load was unloaded")


func test_retry_next_and_wrong_requests() -> void:
	var app := _start()
	await _in_state(app, AppState.Value.MENU)
	equal(await app.flow.go_home_async(), OpStatus.Value.UNAVAILABLE, "home from menu")
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "play")
	equal(await app.flow.retry_async(), OpStatus.Value.SUCCEEDED, "retry")
	equal(await app.flow.next_async(), OpStatus.Value.SUCCEEDED, "next")
	equal(app.flow.state, AppState.Value.IN_RUN, "in run")


func test_dev_wrappers_apply_before_stage_one_and_late_ones_are_refused() -> void:
	var log := RecordingLog.new()
	var composed := [0]
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"log", func(_l: ILog) -> ILog: return log)
		dev.composed.subscribe(func(_c: DevContext) -> void: composed[0] += 1))
	await _in_state(app, AppState.Value.MENU)
	equal(composed[0], 1, "composed once")
	check(log.lines.size() > 0 and log.lines[0].begins_with("Version "), "stage one used the wrapped log")
	equal(log.lines.size() - Array(log.lines).filter(func(l: String) -> bool: return not l.begins_with("Stage ")).size(), 9, "nine stage lines")
	check(not (app.dev as DevAccess).wrap(&"log", func(l: ILog) -> ILog: return l), "late wrap refused")


func test_ten_starts_leave_no_subscribers() -> void:
	var first := 0
	for index in 10:
		var app := _start()
		await _in_state(app, AppState.Value.MENU)
		var events := app.events
		if index == 0:
			first = events.subscriber_count()
		equal(events.subscriber_count(), first, "start %d" % index)
		app.queue_free()
		await frames(2)
		equal(events.subscriber_count(), 0, "quit %d" % index)
		check(not tree.paused, "not left paused %d" % index)


func test_quit_while_a_service_hangs_is_clean() -> void:
	var consent := ConsentService.new()
	consent.set_allowed(ConsentCategory.Value.CRASH_REPORTING, true)
	var reporter := Doubles.HangingCrashReporter.new()
	var app := _start(func(dev: DevAccess) -> void:
		dev.wrap(&"consent", func(_c: IConsentService) -> IConsentService: return consent)
		dev.wrap(&"crash_reporter", func(_r: ICrashReporter) -> ICrashReporter: return reporter))
	await until(func() -> bool: return reporter.starts == 1, "the reporter to start")
	app.queue_free()
	await frames(5)
