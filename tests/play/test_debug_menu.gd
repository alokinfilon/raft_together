extends "res://tests/test_case.gd"
## Phase 32: the debug menu jumps to a level, writes a report, and holds the game while open.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")


func _start() -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	use_fixtures(app, {&"countdown_seconds": 0.1})
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _is_new_active(app: AppRoot, old: RunScope) -> bool:
	var run := app.scenes.current_run
	return run != null and run != old and run.phase == RunPhase.Value.ACTIVE


func test_the_menu_holds_the_game_while_open_and_lets_go() -> void:
	var app: AppRoot = await _start()
	var menu: Node = app.get_node(^"DebugMenu")
	menu.toggle.pressed.emit()
	check(tree.paused and app.pause.reasons().has(PauseReason.Value.DEV_TOOL), "held")
	menu.toggle.pressed.emit()
	check(not tree.paused, "released")


func test_it_jumps_to_a_level_from_the_menu_and_from_inside_a_run() -> void:
	var app: AppRoot = await _start()
	var menu: Node = app.get_node(^"DebugMenu")
	menu.toggle.pressed.emit()
	check(menu.level_buttons.has(FLAT), "a button for the level")
	menu.level_buttons[FLAT].pressed.emit()
	await until(func() -> bool:
		return app.scenes.current_run != null and app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "a run")
	var first := app.scenes.current_run
	menu.jump_to(FLAT)
	await until(func() -> bool: return _is_new_active(app, first), "a new run")
	check(first.is_disposed(), "the old run is gone")


func test_the_report_has_the_facts_and_no_identifier() -> void:
	var app: AppRoot = await _start()
	var menu: Node = app.get_node(^"DebugMenu")
	var path: String = menu.write_report()
	check(not path.is_empty() and FileAccess.file_exists(path), "a file was written")
	var text := FileAccess.get_file_as_string(path)
	for fact: String in ["build:", "commit:", "variant:", "level:", "app state: MENU", "run: none", "pause holds:", "frame cap:", "active faults:"]:
		check(text.contains(fact), "has " + fact)
	for banned: String in ["device", "android_id", "serial", "user://", "profile"]:
		check(not text.to_lower().contains(banned), "no " + banned)
	DirAccess.remove_absolute(path)
