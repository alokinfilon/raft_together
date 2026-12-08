extends "res://tests/test_case.gd"
## G-09, G-10 and the level lifetime: leases, one instance, retry, next, home.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const Fake := preload("res://tests/support/fake_content_provider.gd")

var _content: Fake


func _start(deadline: float = 10.0) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	use_fixtures(app, {&"countdown_seconds": 0.1})
	dev.wrap(&"build_config", func(config: BuildConfig) -> BuildConfig:
		var copy := config.duplicate() as BuildConfig
		copy.scene_load = deadline
		return copy)
	_content = Fake.new()
	var fake := _content
	dev.wrap(&"content_provider", func(_real: IContentProvider) -> IContentProvider:
		fake.catalogue = app.scenes.catalogue
		return fake)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _in_menu(app: AppRoot) -> void:
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	await frames(2)


func _clean(app: AppRoot, what: String) -> void:
	equal(app.world.get_child_count(), 0, what + ": no play scene")
	equal(_content.open_leases(), 0, what + ": no lease left")
	check(not app.scenes.holds_content() and app.scenes.current_run == null, what + ": nothing held")
	check(not tree.paused and not app.overlay.visible, what + ": no cover, not paused")
	check(app.menu.is_menu_visible(), what + ": the menu")


func _slot(app: AppRoot) -> Node:
	return app.world.get_node(^"Play/LevelSlot")


func _win(app: AppRoot) -> void:
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	app.scenes.current_run.referee.force(RunOutcome.Value.WON)
	await until(func() -> bool: return app.result_panel.visible, "the result")


func test_g09_quitting_while_the_content_loads() -> void:
	var app: AppRoot = await _start()
	_content.mode = Fake.Mode.HANGS
	app.menu.play_button.pressed.emit()
	await frames(5)
	equal(app.flow.state, AppState.Value.LOADING_LEVEL, "loading")
	app.lifecycle.back_requested()
	await _in_menu(app)
	equal(app.menu.message_key(), "", "quitting is not a failure")
	_content.released.emit()  # the load lands late
	await frames(3)
	equal(_content.leases.size(), 1, "a lease arrived")
	_clean(app, "quit during load")


func test_g09_quitting_while_the_run_is_being_prepared() -> void:
	var app: AppRoot = await _start()
	_content.before_handing_over = func() -> void: app.lifecycle.back_requested.call_deferred()
	var status: OpStatus.Value = await app.flow.play_level_async(FLAT)
	equal(status, OpStatus.Value.CANCELLED, "cancelled")
	await _in_menu(app)
	_clean(app, "quit during preparing")


func test_g10_content_that_fails_shows_a_message() -> void:
	var app: AppRoot = await _start()
	_content.mode = Fake.Mode.FAILS
	expected_errors = 1
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.FAILED, "failed")
	await _in_menu(app)
	equal(app.menu.message_key(), AppFlow.LOAD_FAILED_KEY, "message")
	_clean(app, "failed load")
	_content.mode = Fake.Mode.WORKS
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "and works next time")


func test_g10_content_that_never_comes_times_out() -> void:
	var app: AppRoot = await _start(0.2)
	_content.mode = Fake.Mode.HANGS
	expected_errors = 1
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.TIMED_OUT, "timed out")
	await _in_menu(app)
	equal(app.menu.message_key(), AppFlow.LOAD_FAILED_KEY, "message")
	_content.released.emit()
	await frames(3)
	_clean(app, "late lease")


func test_an_unknown_level_shows_a_message() -> void:
	var app: AppRoot = await _start()
	expected_errors = 2  # the id, then the load
	equal(await app.flow.play_level_async("level.nowhere"), OpStatus.Value.FAILED, "failed")
	await _in_menu(app)
	equal(app.menu.message_key(), AppFlow.LOAD_FAILED_KEY, "message")
	_clean(app, "unknown id")


func test_one_load_at_a_time() -> void:
	var app: AppRoot = await _start()
	app.menu.play_button.pressed.emit()
	app.menu.play_button.pressed.emit()
	equal(await app.scenes.load_run_async(FLAT), OpStatus.Value.UNAVAILABLE, "busy")
	equal(await app.flow.retry_async(), OpStatus.Value.UNAVAILABLE, "no retry while loading")
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "the run")
	equal(_content.leases.size(), 1, "one load")


func test_retry_keeps_the_lease_next_changes_it_and_home_returns_it() -> void:
	var app: AppRoot = await _start()
	await app.flow.play_level_async(FLAT)
	equal(_slot(app).get_child_count(), 2, "one level, one raft")
	await app.flow.retry_async()
	await frames(2)
	equal(_content.leases.size(), 1, "retry used the same lease")
	equal(_slot(app).get_child_count(), 2, "still one of each")

	await _win(app)
	check(app.result_panel.next_button.visible, "there is a next level")
	app.result_panel.next_button.pressed.emit()
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "next")
	await frames(2)
	equal(app.scenes.level_id, OBSTACLE, "the next one")
	equal(_content.leases.size(), 2, "a new lease")
	equal(_content.open_leases(), 1, "the old one returned")
	equal(_slot(app).get_child_count(), 2, "one level, one raft")

	await _win(app)
	check(not app.result_panel.next_button.visible, "no level after the last")
	app.result_panel.home_button.pressed.emit()
	await _in_menu(app)
	_clean(app, "home")


func test_next_after_the_last_level_goes_home() -> void:
	var app: AppRoot = await _start()
	await app.flow.play_level_async(OBSTACLE)
	await app.flow.next_async()
	await _in_menu(app)
	_clean(app, "last level")


func test_a_checkpoint_is_where_the_raft_comes_back() -> void:
	var app: AppRoot = await _start()
	await app.flow.play_level_async(OBSTACLE)
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.ACTIVE, "active")
	run.contacts.report(ContactReport.new(ContactKind.Value.CHECKPOINT, run.level.checkpoints[0].entity_id, 0.0, 0))
	for index in 3:
		await tree.physics_frame
	run.contacts.report(ContactReport.new(ContactKind.Value.OUT_OF_BOUNDS))
	for index in 4:
		await tree.physics_frame
	var marker := run.level.checkpoints[0]
	check(run.motor.global_position.distance_to(marker.global_position) < 0.1, "at the checkpoint")
	check(absf(angle_difference(run.motor.global_rotation.y, marker.global_rotation.y)) < 0.01, "facing down the course")


func test_entity_ids_are_the_same_every_time() -> void:
	var app: AppRoot = await _start()
	await app.flow.play_level_async(OBSTACLE)
	var ids := func() -> Array:
		var level := app.scenes.current_run.level
		return [level.finish.entity_id] + level.checkpoints.map(func(c: CheckpointMarker) -> int: return c.entity_id)
	var first: Array = ids.call()
	await app.flow.retry_async()
	equal(ids.call(), first, "same ids")
	equal(first, [1, 2], "in list order")


func test_a_level_without_a_finish_leaves_nothing_behind() -> void:
	var app: AppRoot = await _start()
	var level := (load(FIXTURES) as GameCatalogue).levels[0].prefab.instantiate() as LevelRoot
	level.finish = null
	var broken := PackedScene.new()
	broken.pack(level)
	level.free()
	app.scenes.catalogue.level(FLAT).prefab = broken
	expected_errors = 2  # the compose and the load
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.FAILED, "refused")
	await _in_menu(app)
	_clean(app, "invalid level")


func test_the_play_scene_holds_no_ui_or_second_listener() -> void:
	var play := (load("res://scenes/play.tscn") as PackedScene).instantiate()
	for child in play.get_children():
		check(not (child is CanvasLayer or child is Control or child is AudioListener3D), child.name)
	play.free()
