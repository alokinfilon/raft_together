extends "res://tests/test_case.gd"
## Screens in the running game: back, the quit question, popups during a run and loading.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")

var _quits := [0]


func _start(real_text: bool = false) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	use_fixtures(app, {&"countdown_seconds": 0.1})
	var quits := _quits
	dev.wrap(&"quit", func(_real: Callable) -> Callable: return func() -> void: quits[0] += 1)
	if real_text:
		dev.wrap(&"text_source", func(_echo: ITextSource) -> ITextSource: return EngineTextSource.new(null))
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _confirm(app: AppRoot) -> ConfirmScreen:
	return app.router.view_of(ScreenId.Value.CONFIRM) as ConfirmScreen


func _touch_thrust(app: AppRoot, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = app.controls.thrust.get_global_rect().get_center()
	event.pressed = down
	app.controls.thrust._input(event)


func test_back_on_the_menu_asks_before_closing() -> void:
	var app: AppRoot = await _start()
	app.lifecycle.back_requested()
	equal(app.prompts.showing(), "confirm.quit", "asked")
	app.lifecycle.back_requested()
	equal([app.prompts.showing(), _quits[0]], ["", 0], "back means no")
	check(app.menu.is_menu_visible(), "the menu again")
	app.lifecycle.back_requested()
	_confirm(app).yes_button.pressed.emit()
	equal(_quits[0], 1, "yes closes")


func test_leaving_the_app_with_a_question_up_keeps_the_one_question() -> void:
	var app: AppRoot = await _start()
	app.lifecycle.back_requested()
	app.lifecycle.app_paused()
	app.lifecycle.app_resumed()
	equal(app.prompts.showing(), "confirm.quit", "still there")
	_confirm(app).no_button.pressed.emit()
	equal(app.prompts.showing(), "", "and only once")


func test_a_popup_during_a_run_releases_and_stills_the_controls() -> void:
	var app: AppRoot = await _start()
	await app.flow.play_level_async(FLAT)
	await frames(2)
	_touch_thrust(app, true)
	await frames(2)
	check(app.controls.thrust.is_held(), "held")
	app.prompts.notice("save.failed")
	check(not app.controls.thrust.is_held(), "let go")
	_touch_thrust(app, false)
	_touch_thrust(app, true)
	await frames(2)
	check(not app.controls.thrust.is_held(), "does not answer under a popup")
	_touch_thrust(app, false)
	app.lifecycle.back_requested()
	check(not app.pause_panel.visible and app.prompts.showing().is_empty(), "back closed only the popup")
	_touch_thrust(app, true)
	await frames(2)
	check(app.controls.thrust.is_held(), "answers again")
	_touch_thrust(app, false)


func test_a_popup_raised_while_loading_pauses_the_run() -> void:
	var app: AppRoot = await _start()
	app.menu.play_button.pressed.emit()
	equal(app.flow.state, AppState.Value.LOADING_LEVEL, "still loading")
	app.prompts.notice("save.failed")
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "the run")
	check(app.pause_panel.visible and tree.paused, "paused behind the popup")
	await frames(2)
	_touch_thrust(app, true)
	await frames(2)
	check(not app.controls.thrust.is_held(), "controls do not answer")
	_touch_thrust(app, false)
	app.lifecycle.back_requested()
	check(app.prompts.showing().is_empty() and app.pause_panel.visible, "closing the popup leaves the pause menu")


func test_a_load_reports_progress_and_double_tap_loads_once() -> void:
	var app: AppRoot = await _start()
	var steps: Array = []
	app.scenes.on_progress = func(fraction: float) -> void: steps.append(fraction)
	app.menu.play_button.pressed.emit()
	app.menu.play_button.pressed.emit()
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "the run")
	equal(steps, [0.0, 0.4, 0.7, 1.0], "one load, in steps")
	check(not app.router.holds(ScreenId.Value.MENU), "the menu left the stack")


func test_the_screens_show_words() -> void:
	var app: AppRoot = await _start(true)
	equal(app.menu.play_button.text, "Play", "menu")
	app.lifecycle.back_requested()
	equal(_confirm(app).message_label.text, "Close the game?", "popup")
