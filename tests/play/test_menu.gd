extends "res://tests/test_case.gd"
## Home, the level list, the messages at start, quitting and erasing progress.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const MemorySaveStore := preload("res://tests/support/memory_save_store.gd")
const Fault := preload("res://src/boot/dev_seam/faulting_save_store.gd")

var _quits := [0]


class Locked extends LevelAvailability:
	func is_open(level_id: String) -> bool:
		return level_id == "level.fixture.flat"


func _start(store: MemorySaveStore, empty_catalogue: bool = false) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	dev.wrap(&"save_store", func(_real: ISaveStore) -> ISaveStore: return store)
	use_fixtures(app, {&"countdown_seconds": 0.1})
	if empty_catalogue:
		dev.wrap(&"catalogue", func(_real: GameCatalogue) -> GameCatalogue: return GameCatalogue.new())
	var quits := _quits
	dev.wrap(&"quit", func(_real: Callable) -> Callable: return func() -> void: quits[0] += 1)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _returning() -> MemorySaveStore:
	return MemorySaveStore.new().welcomed() as MemorySaveStore


func _stored(content: Dictionary, schema: int = 1) -> PackedByteArray:
	return JsonProfileSerializer.new().encode(schema, 0.0, content)


func _payload(store: MemorySaveStore) -> Dictionary:
	return JsonProfileSerializer.new().try_decode(store.files[ISaveStore.File.PRIMARY]).payload


func _list(app: AppRoot) -> LevelSelectScreen:
	return app.router.view_of(ScreenId.Value.LEVEL_SELECT) as LevelSelectScreen


func _settings(app: AppRoot) -> SettingsScreen:
	return app.router.view_of(ScreenId.Value.SETTINGS) as SettingsScreen


func _privacy(app: AppRoot) -> PrivacyScreen:
	return app.router.view_of(ScreenId.Value.PRIVACY) as PrivacyScreen


func _ok(app: AppRoot) -> void:
	(app.router.view_of(ScreenId.Value.NOTICE) as NoticeScreen).ok_button.pressed.emit()


func _answer(app: AppRoot, yes: bool) -> void:
	var view := app.router.view_of(ScreenId.Value.CONFIRM) as ConfirmScreen
	(view.yes_button if yes else view.no_button).pressed.emit()


func _in_run(app: AppRoot) -> void:
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "the run")


func _win(app: AppRoot) -> void:
	await _in_run(app)
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	app.scenes.current_run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return app.router.holds(ScreenId.Value.RESULT), "the result")


func _home_again(app: AppRoot) -> void:
	app.result_view.home_button.pressed.emit()
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")


func test_a_first_start_welcomes_once_and_remembers() -> void:
	var store := MemorySaveStore.new()
	var app: AppRoot = await _start(store)
	equal(app.prompts.showing(), "welcome.message", "welcomed")
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	equal(app.prompts.showing(), "welcome.message", "still there after leaving the app")
	_ok(app)
	equal(app.prompts.showing(), "", "closed")
	check(Milestones.WELCOME_SEEN in _payload(store).milestones, "written at once")
	await app.flow.play_level_async(FLAT)
	await app.flow.go_home_async()
	equal(app.prompts.showing(), "", "not again this time")
	app.queue_free()
	await frames(2)
	var again: AppRoot = await _start(store)
	equal(again.prompts.showing(), "", "nor next time")


func test_a_welcome_that_cannot_be_saved_does_not_block_the_menu() -> void:
	var store := MemorySaveStore.new()
	store.unwritable = true
	var app: AppRoot = await _start(store)
	expected_errors = 2  # the welcome now, and again on the way out
	_ok(app)
	app.menu.play_button.pressed.emit()
	check(app.router.holds(ScreenId.Value.LEVEL_SELECT), "on to the levels")


func test_a_damaged_save_is_announced() -> void:
	var restored := _returning()
	restored.files = {ISaveStore.File.PRIMARY: "junk".to_utf8_buffer(),
		ISaveStore.File.BACKUP: restored.files[ISaveStore.File.PRIMARY]}
	var app: AppRoot = await _start(restored)
	equal(app.prompts.showing(), "save.recovered", "restored")
	app.queue_free()
	await frames(2)
	var lost := MemorySaveStore.new()
	lost.files = {ISaveStore.File.PRIMARY: "junk".to_utf8_buffer()}
	expected_errors = 1
	var fresh: AppRoot = await _start(lost)
	equal(fresh.prompts.showing(), "save.started_fresh", "fresh")


func test_a_newer_save_is_marked_never_erased_and_never_written() -> void:
	var store := MemorySaveStore.new()
	store.files = {ISaveStore.File.PRIMARY: _stored({}, 1000)}
	expected_errors = 1
	var app: AppRoot = await _start(store)
	equal(app.prompts.showing(), "save.newer_version", "told")
	_ok(app)
	check(app.menu.read_only_label.visible, "marked on home")
	app.menu.settings_button.pressed.emit()
	var settings_view := _settings(app)
	check(settings_view.read_only_label.visible and not settings_view.reset_button.visible, "marked, no erase")
	settings_view.reset_button.pressed.emit()
	equal(app.prompts.showing(), "", "and the button does nothing")
	settings_view.back_button.pressed.emit()
	tap_play(app)
	await _win(app)
	await _home_again(app)
	equal(store.writes, 0, "nothing written")


func test_the_list_shows_what_has_been_done() -> void:
	var store := _returning()
	store.files[ISaveStore.File.PRIMARY] = _stored({"milestones": [Milestones.WELCOME_SEEN],
		"levels": {"level.gone": {"completed": true}}})
	var app: AppRoot = await _start(store)
	app.menu.play_button.pressed.emit()
	var ids: Array = _list(app).tiles.map(func(t: LevelTileView) -> String: return t.level_id)
	equal(ids, app.scenes.catalogue.levels.map(func(l: LevelDefinition) -> String: return l.id), "in order")
	var first := _list(app).tiles[0]
	equal([first.status_label.text, first.mark.visible], ["levels.not_done", false], "never played")
	check(first.picture.texture == first.placeholder, "a picture even without one")
	first.pressed.emit()
	await _win(app)
	await _home_again(app)
	check(app.router.top() == ScreenId.Value.LEVEL_SELECT, "back on the list")
	first = _list(app).tiles[0]
	check(first.status_label.text.contains("levels.best") and first.mark.visible, first.status_label.text)
	check(_payload(store).levels.has("level.gone"), "an unknown level is kept")


func test_back_walks_from_the_list_to_home_to_the_question() -> void:
	var store := _returning()
	var app: AppRoot = await _start(store)
	app.menu.play_button.pressed.emit()
	app.menu.play_button.pressed.emit()
	app.lifecycle.back_requested()
	check(app.router.top() == ScreenId.Value.HOME, "home, after one list only")
	app.menu.play_button.pressed.emit()
	_list(app).back_button.pressed.emit()
	check(app.router.top() == ScreenId.Value.HOME, "the button too")
	app.lifecycle.back_requested()
	equal(app.prompts.showing(), "confirm.quit", "asked")
	app.profile.select_cosmetic("slot.a", "cosmetic.b")
	_answer(app, true)
	equal([_quits[0], store.writes], [1, 1], "written, then closed")


func test_a_run_not_started_from_the_list_returns_home() -> void:
	var app: AppRoot = await _start(_returning())
	await app.flow.play_level_async(FLAT)
	await app.flow.go_home_async()
	check(app.router.top() == ScreenId.Value.HOME, "home")
	check(not app.router.holds(ScreenId.Value.LEVEL_SELECT), "no list under it")


func test_a_cancelled_load_leaves_the_list_ready() -> void:
	var app: AppRoot = await _start(_returning())
	tap_play(app)
	app.lifecycle.back_requested()
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	check(app.router.top() == ScreenId.Value.LEVEL_SELECT, "the list")
	_list(app).tiles[0].pressed.emit()
	await _in_run(app)


func test_locked_levels_cannot_be_chosen() -> void:
	var app: AppRoot = await _start(_returning())
	app.availability = Locked.new()
	app.menu.play_button.pressed.emit()
	var locked := _list(app).tiles[1]
	equal([locked.disabled, locked.status_label.text, locked.mark.visible], [true, "levels.locked", true], "shown locked")
	check(locked.mark.texture == locked.locked_mark, "with the lock")


func test_no_levels_says_so_and_back_works() -> void:
	var app: AppRoot = await _start(_returning(), true)
	app.menu.play_button.pressed.emit()
	check(_list(app).message_label.visible and _list(app).tiles.is_empty(), "said")
	_list(app).back_button.pressed.emit()
	check(app.router.top() == ScreenId.Value.HOME, "home")


func test_erasing_takes_two_yes_answers() -> void:
	var store := _returning()
	var app: AppRoot = await _start(store)
	tap_play(app)
	await _win(app)
	await _home_again(app)
	app.lifecycle.back_requested()  # the list, down to Home
	app.menu.settings_button.pressed.emit()
	var settings_view := _settings(app)
	for answers: Array in [[false], [true, false]]:
		settings_view.reset_button.pressed.emit()
		for yes: bool in answers:
			_answer(app, yes)
		equal(app.prompts.showing(), "", "stopped")
		check(app.profile.current.find_level(FLAT) != null, "kept")
	settings_view.reset_button.pressed.emit()
	equal(app.prompts.showing(), "reset.first", "first question")
	_answer(app, true)
	equal(app.prompts.showing(), "reset.second", "second question")
	_answer(app, true)
	equal(app.prompts.showing(), "", "done, with no new welcome")
	check(app.profile.current.find_level(FLAT) == null, "gone")
	check(not store.files.has(ISaveStore.File.BACKUP), "and no copy left")


func test_a_failed_erase_says_so_and_changes_nothing() -> void:
	var store := _returning()
	var app: AppRoot = await _start(store)
	tap_play(app)
	await _win(app)
	await _home_again(app)
	app.lifecycle.back_requested()
	store.unwritable = true
	app.menu.settings_button.pressed.emit()
	_settings(app).reset_button.pressed.emit()
	_answer(app, true)
	_answer(app, true)
	equal(app.prompts.showing(), "reset.failed", "told")
	check(app.profile.current.find_level(FLAT) != null, "kept")


func test_settings_and_privacy_screens_work_and_controls_update_hud() -> void:
	var app: AppRoot = await _start(_returning())
	app.menu.privacy_button.pressed.emit()
	check(app.router.top() == ScreenId.Value.PRIVACY, "privacy opened")
	var privacy_view := _privacy(app)
	check(not privacy_view.body_label.text.is_empty(), "body shown")
	check(privacy_view.find_children("*", "CheckButton", true, false).is_empty(), "no consent switch while nothing is collected")
	privacy_view.back_button.pressed.emit()
	check(app.router.top() == ScreenId.Value.HOME, "back from privacy")

	app.menu.settings_button.pressed.emit()
	check(app.router.top() == ScreenId.Value.SETTINGS, "settings opened")
	var settings_view := _settings(app)
	settings_view.mute_check.button_pressed = true
	check(AudioServer.is_bus_mute(0), "audio muted")
	settings_view.mute_check.button_pressed = false
	check(not AudioServer.is_bus_mute(0), "audio unmuted")
	settings_view.high_fps_check.button_pressed = true
	equal(Engine.max_fps, PlatformPolicy.HIGH_FRAME_CAP, "60 fps enabled")
	settings_view.high_fps_check.button_pressed = false
	equal(Engine.max_fps, PlatformPolicy.FRAME_CAP, "30 fps restored")
	settings_view.swap_check.button_pressed = true
	settings_view.scale_slider.value = 1.25
	settings_view.back_button.pressed.emit()
	check(app.router.top() == ScreenId.Value.HOME, "back from settings")

	tap_play(app)
	await _in_run(app)
	equal(app.hud.steer.anchor_left, 1.0, "steer moved right")
	equal(app.hud.thrust.anchor_left, 0.0, "thrust moved left")
	equal(app.hud.steer.size, Vector2(500.0, 500.0), "steer scaled 125%")


## The development choice of start-up message leaves the real save alone.
func test_each_message_can_be_produced_for_a_look() -> void:
	var real := _returning()
	var before := real.files.duplicate()
	var wanted := {Fault.RECOVERED: ProfileStatus.Value.RECOVERED_FROM_BACKUP,
		Fault.FRESH: ProfileStatus.Value.STARTED_FRESH, Fault.NEWER: ProfileStatus.Value.READ_ONLY}
	expected_errors = 2  # starting fresh and a newer save are both logged
	for fault: String in wanted:
		var repository := ProfileRepository.new(Fault.new(real, fault, JsonProfileSerializer.new()),
			JsonProfileSerializer.new(), ProfileMigrator.new(), SystemClock.new(), AppEvents.new(LogDouble.new()),
			EngineLogSink.new(ILog.Level.ERROR))
		equal(repository.load_profile(), wanted[fault], fault)
	equal(real.files, before, "untouched")
	equal(real.writes, 0, "and unwritten")
