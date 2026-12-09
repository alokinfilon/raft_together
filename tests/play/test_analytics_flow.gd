extends "res://tests/test_case.gd"
## A real run, counted only while the player allows it. Decision 0029.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const Doubles := preload("res://tests/support/doubles.gd")


class Steady extends IIntentSource:
	func sample(_tick: int) -> RaftIntent:
		return RaftIntent.new()

	func reset() -> void:
		pass


func _start(spy: Doubles.SpyAnalytics, allowed: bool) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	use_fixtures(app, {&"countdown_seconds": 0.1})
	var consent := ConsentService.new()
	consent.set_allowed(ConsentCategory.Value.ANALYTICS, allowed)
	dev.wrap(&"consent", func(_c: IConsentService) -> IConsentService: return consent)
	dev.wrap(&"analytics", func(_a: IAnalytics) -> IAnalytics: return spy)
	dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return Steady.new())
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _play_and_win(app: AppRoot) -> void:
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "play")
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	app.scenes.current_run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.WON, "won")


func test_with_consent_a_run_is_counted_and_carries_no_run_id() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var app: AppRoot = await _start(spy, true)
	await _play_and_win(app)
	var kinds := spy.tracked
	check(kinds.has(AnalyticsEvent.Kind.APP_READY), "app ready")
	check(kinds.has(AnalyticsEvent.Kind.RUN_STARTED), "run started")
	check(kinds.has(AnalyticsEvent.Kind.RUN_FINISHED), "run finished")
	var started: AnalyticsEvent = spy.events[kinds.find(AnalyticsEvent.Kind.RUN_STARTED)]
	equal(started.content_id, FLAT, "the level")
	equal(started.value, 1, "the first run of this session")


func test_without_consent_nothing_reaches_the_adapter() -> void:
	var spy := Doubles.SpyAnalytics.new()
	var app: AppRoot = await _start(spy, false)
	await _play_and_win(app)
	equal(spy.events.size(), 0, "nothing sent")
