extends "res://tests/test_case.gd"
## Saving in the running game: what boot says, and when progress is written.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const MemorySaveStore := preload("res://tests/support/memory_save_store.gd")


func _start(store: MemorySaveStore) -> AppRoot:
	if store.files.is_empty():
		store.welcomed()
	var app := BOOTSTRAP.instantiate() as AppRoot
	(app.dev as DevAccess).wrap(&"save_store", func(_real: ISaveStore) -> ISaveStore: return store)
	use_fixtures(app, {&"countdown_seconds": 0.1})
	spawned.append(app)
	tree.root.add_child(app)
	return app


func _in_menu(store: MemorySaveStore) -> AppRoot:
	var app := _start(store)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _playing(store: MemorySaveStore) -> AppRoot:
	var app: AppRoot = await _in_menu(store)
	await app.flow.play_level_async(FLAT)
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.ACTIVE, "active")
	return app


func _payload(store: MemorySaveStore) -> Dictionary:
	return JsonProfileSerializer.new().try_decode(store.files[ISaveStore.File.PRIMARY]).payload


func test_a_finished_run_is_saved_once_before_it_is_shown() -> void:
	var store := MemorySaveStore.new()
	var app: AppRoot = await _playing(store)
	var written_when_shown: Array = []
	var present := app.flow.present_result
	app.flow.present_result = func(result: RunResult) -> void:
		written_when_shown.append(store.writes)
		present.call(result)
	app.scenes.current_run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return app.router.holds(ScreenId.Value.RESULT), "the result")
	equal(written_when_shown, [1], "already written")
	await frames(3)
	equal(store.writes, 1, "once")
	equal(_payload(store).levels[FLAT].attempts, 1, "one attempt")
	equal(_payload(store).levels[FLAT].completed, true, "won")


func test_leaving_the_app_writes_only_what_changed() -> void:
	var store := MemorySaveStore.new()
	var app: AppRoot = await _in_menu(store)
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	equal(store.writes, 0, "nothing to write in the menu")
	app.profile.select_cosmetic("slot", "item")
	app.lifecycle.app_paused()
	equal(store.writes, 1, "written before the call returned")
	app.lifecycle.app_resumed()


func test_quitting_during_a_run_records_no_result() -> void:
	var store := MemorySaveStore.new()
	var app: AppRoot = await _playing(store)
	app.queue_free()
	await frames(2)
	equal(store.writes, 0, "nothing")


func test_quitting_writes_what_is_waiting() -> void:
	var store := MemorySaveStore.new()
	var app: AppRoot = await _in_menu(store)
	app.profile.select_cosmetic("slot", "item")
	app.queue_free()
	await frames(2)
	equal(store.writes, 1, "written on the way out")


func test_a_healthy_start_says_nothing() -> void:
	var app: AppRoot = await _in_menu(MemorySaveStore.new())
	equal(app.prompts.showing(), "", "no notice")


func test_each_loading_trouble_is_told_once() -> void:
	expected_errors = 2  # starting fresh and a newer schema are reported
	var newer := JsonProfileSerializer.new().encode(99, 0.0, {})
	var good := JsonProfileSerializer.new().encode(1, 0.0, {})
	var cases := {
		"save.recovered": {ISaveStore.File.BACKUP: good},
		"save.started_fresh": {ISaveStore.File.PRIMARY: PackedByteArray()},
		"save.newer_version": {ISaveStore.File.PRIMARY: newer},
	}
	for key: String in cases:
		var store := MemorySaveStore.new()
		store.files = cases[key].duplicate()
		var app: AppRoot = await _in_menu(store)
		var view := app.router.view_of(ScreenId.Value.NOTICE) as NoticeScreen
		equal([view.visible, view.message_label.text], [true, key], key)
		view.ok_button.pressed.emit()
		check(not view.visible and app.prompts.showing().is_empty(), "dismissed")
		await app.flow.play_level_async(FLAT)
		await app.flow.go_home_async()
		equal(app.prompts.showing(), "", "not said again")
		app.queue_free()
		await frames(2)


func test_unreadable_storage_stops_boot_until_a_retry_works() -> void:
	expected_errors = 1
	var store := MemorySaveStore.new()
	store.unreadable = true
	var app := _start(store)
	await until(func() -> bool: return app.error_panel.visible, "the error panel")
	equal(app.boot.failed_stage, "profile", "where")
	store.unreadable = false
	app.error_panel.retry_pressed.emit()
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	equal(app.profile.status, ProfileStatus.Value.HEALTHY, "loaded")


func test_repeated_failure_to_save_is_told() -> void:
	expected_errors = 4  # three, and one more for the write on the way out
	var store := MemorySaveStore.new()
	var app: AppRoot = await _in_menu(store)
	store.unwritable = true
	for index in 3:
		equal(app.prompts.showing(), "", "not yet")
		app.profile.mark_milestone("m%d" % index)
	equal(app.prompts.showing(), "save.failed", "told")
