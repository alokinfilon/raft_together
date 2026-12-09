extends "res://tests/test_case.gd"
## G-08: ten retries leave nothing behind.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const Census := preload("res://tests/support/run_census.gd")


func _play() -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	use_fixtures(app, {&"countdown_seconds": 0.1})
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	equal(await app.flow.play_level_async(OBSTACLE), OpStatus.Value.SUCCEEDED, "play")
	await frames(3)
	return app


func _levels(app: AppRoot) -> int:
	var slot := app.world.get_node_or_null(^"Play/LevelSlot")
	if slot == null:
		return 0
	return slot.get_children().filter(func(n: Node) -> bool: return n is LevelRoot).size()


## Counts the levels at the moment one is put in, which is when two could overlap.
func _watch_levels(app: AppRoot, most: Array) -> void:
	var slot := app.world.get_node(^"Play/LevelSlot")
	slot.child_entered_tree.connect(func(node: Node) -> void:
		if node is LevelRoot:
			most[0] = maxi(most[0], _levels(app)))


func test_g08_ten_retries_leave_the_same_as_one_run() -> void:
	time_limit_msec = 30000
	var app: AppRoot = await _play()
	var first := Census.take(app)
	equal(first["levels"], 1, "one level")
	var most: Array = [1]
	_watch_levels(app, most)
	for round in 10:
		var old := app.scenes.current_run
		await until(func() -> bool: return old.ticker.tick >= 55, "something spawned")
		equal(await app.flow.retry_async(), OpStatus.Value.SUCCEEDED, "retry %d" % round)
		await frames(3)
		check(old.is_disposed(), "old run disposed")
		equal(old.events.subscriber_count(), 0, "and deaf")
		equal(Census.differences(first, Census.take(app)), PackedStringArray(), "after retry %d" % round)
	equal(most[0], 1, "never two levels at once")


func test_next_and_home_do_not_leave_two_levels() -> void:
	var app: AppRoot = await _play()
	var most: Array = [1]
	_watch_levels(app, most)
	await app.flow.play_level_async(FLAT)
	await app.flow.play_level_async(OBSTACLE)
	await app.flow.go_home_async()
	await frames(3)
	equal(most[0], 1, "never two")
	equal(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), 0, "pooled instances freed")


func test_the_census_names_a_leaked_listener() -> void:
	var app: AppRoot = await _play()
	var first := Census.take(app)
	var leak := app.events.pause_changed.subscribe(func(_paused: bool) -> void: pass)
	var found := Census.differences(first, Census.take(app))
	check(found.size() == 1 and found[0].begins_with("pause_changed"), str(found))
	leak.dispose()


func test_a_failing_release_does_not_stop_the_others() -> void:
	var app: AppRoot = await _play()
	var run := app.scenes.current_run
	run.own(func() -> void:
		var nothing: Object = null
		nothing.free())
	expected_errors = 1
	await app.flow.go_home_async()
	await frames(3)
	check(run.is_disposed(), "disposed")
	equal(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), 0, "pools still freed")
