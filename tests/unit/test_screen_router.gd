extends "res://tests/test_case.gd"
## The screen stack and the popups waiting on it.

const RecordingLog := preload("res://tests/support/recording_log.gd")


class Presenter extends ScreenPresenter:
	var behaviour := BackBehaviour.Value.POP
	var works := true
	var entered := 0
	var exited := 0
	var backs := 0

	func back_behaviour() -> BackBehaviour.Value:
		return behaviour

	func enter() -> bool:
		entered += 1
		return works

	func exit() -> void:
		exited += 1

	func handle_back() -> void:
		backs += 1


var _log := RecordingLog.new()
var _screens: Node
var _popups: Node
var _router: ScreenRouter
var _made := {}


func _setup() -> void:
	_screens = Node.new()
	_popups = Node.new()
	for node: Node in [_screens, _popups]:
		spawned.append(node)
		tree.root.add_child(node)
	_router = ScreenRouter.new({ScreenLayer.Value.SCREENS: _screens, ScreenLayer.Value.POPUPS: _popups}, _log)
	for id: int in ScreenId.Value.values():
		var presenter := Presenter.new()
		_made[id] = presenter
		var layer := ScreenLayer.Value.SCREENS if id == ScreenId.Value.HOME else ScreenLayer.Value.POPUPS
		_router.register(id, func() -> ScreenView:
			var view := ScreenView.new()
			view.layer = layer
			return view, func(_view: ScreenView) -> ScreenPresenter: return presenter)


func _shown() -> Array:
	return ScreenId.Value.values().filter(func(id: int) -> bool:
		return _router.view_of(id) != null and _router.view_of(id).visible)


func test_push_enters_once_and_pop_reveals_what_was_covered() -> void:
	_setup()
	var seen: Array = []
	var watch := _router.changed.subscribe(func(top: int) -> void: seen.append(top))
	check(_router.push(ScreenId.Value.HOME), "pushed")
	check(not _router.push(ScreenId.Value.HOME), "the same again is ignored")
	_router.push(ScreenId.Value.NOTICE)
	var menu: Presenter = _made[ScreenId.Value.HOME]
	equal([menu.entered, menu.exited], [1, 0], "covered, not ended")
	equal(_shown(), [ScreenId.Value.HOME, ScreenId.Value.NOTICE], "a popup leaves it visible")
	_router.pop()
	equal(_made[ScreenId.Value.NOTICE].exited, 1, "the popup ended")
	equal(_shown(), [ScreenId.Value.HOME], "revealed")
	equal(seen, [ScreenId.Value.HOME, ScreenId.Value.NOTICE, ScreenId.Value.HOME], "each change told")
	watch.dispose()


func test_a_screen_pushed_under_stays_behind_the_popup() -> void:
	_setup()
	_router.push(ScreenId.Value.NOTICE)
	_router.push_under(ScreenId.Value.HOME)
	equal(_router.top(), ScreenId.Value.NOTICE, "still on top")
	check(_router.view_of(ScreenId.Value.HOME).get_parent() == _screens, "on its own canvas")


func test_back_does_what_the_top_screen_declares() -> void:
	_setup()
	var asked := [0]
	_router.confirm_quit = func() -> void: asked[0] += 1
	check(not _router.back(), "nothing to go back from")
	var notice: Presenter = _made[ScreenId.Value.NOTICE]
	_router.push(ScreenId.Value.NOTICE)
	for behaviour: int in [BackBehaviour.Value.IGNORE, BackBehaviour.Value.CONFIRM_QUIT, BackBehaviour.Value.CUSTOM]:
		notice.behaviour = behaviour
		check(_router.back(), "handled")
		equal(_router.top(), ScreenId.Value.NOTICE, "stays")
	equal([asked[0], notice.backs], [1, 1], "quit asked, custom called")
	notice.behaviour = BackBehaviour.Value.POP
	_router.back()
	equal(_router.top(), -1, "popped")


func test_a_screen_that_cannot_be_shown_leaves_the_stack_as_it_was() -> void:
	_setup()
	_router.push(ScreenId.Value.HOME)
	_made[ScreenId.Value.NOTICE].works = false
	check(not _router.push(ScreenId.Value.NOTICE), "refused")
	equal([_router.top(), _shown()], [ScreenId.Value.HOME, [ScreenId.Value.HOME]], "unchanged")
	var bare := ScreenRouter.new({}, _log)
	check(not bare.push(ScreenId.Value.HOME), "no screen registered")
	equal(_log.levels.count(ILog.Level.ERROR), 2, "both logged")


func test_modal_is_told_when_it_starts_and_ends() -> void:
	_setup()
	var told: Array = []
	_router.modal_changed = func(modal: bool) -> void: told.append(modal)
	_router.push(ScreenId.Value.HOME)
	_router.push(ScreenId.Value.NOTICE)
	_router.push(ScreenId.Value.CONFIRM)
	_router.dispose()
	equal(told, [true, false], "once each")
	for id: int in [ScreenId.Value.HOME, ScreenId.Value.NOTICE, ScreenId.Value.CONFIRM]:
		equal((_made[id] as Presenter).exited, 1, "all ended on quit")


func test_two_requests_show_one_then_the_other() -> void:
	_setup()
	var prompts := ScreenPrompts.new(_router)
	var yes := [0]
	prompts.confirm("a.first", func() -> void: yes[0] += 1)
	prompts.notice("a.second")
	prompts.notice("a.second")
	equal([prompts.showing(), _router.top()], ["a.first", ScreenId.Value.CONFIRM], "one at a time")
	prompts.answer(true)
	equal([yes[0], prompts.showing()], [1, "a.second"], "then the next")
	prompts.answer(false)
	equal([prompts.showing(), _router.top()], ["", -1], "asked once each")


func test_safe_margins() -> void:
	var view := Vector2(2400, 1080)
	var notch := SafeArea.margins_for(Rect2i(100, 0, 2200, 1040), Vector2i(2400, 1080), view)
	equal(notch, Vector4(100, 0, 100, 40), "each side")
	equal(SafeArea.margins_for(Rect2i(0, 0, 1200, 540), Vector2i(1200, 540), view), Vector4.ZERO, "no cut-out")
	equal(SafeArea.margins_for(Rect2i(), Vector2i(2400, 1080), view), Vector4.ZERO, "no area given")
	equal(SafeArea.margins_for(Rect2i(2000, 900, 100, 100), Vector2i(2400, 1080), view).x, 600.0, "at most a quarter")


func test_a_popup_put_underneath_is_drawn_underneath() -> void:
	_setup()
	_router.push(ScreenId.Value.NOTICE)
	_router.push_under(ScreenId.Value.CONFIRM)
	equal(_router.top(), ScreenId.Value.NOTICE, "the message stays on top")
	check(_router.view_of(ScreenId.Value.CONFIRM).get_index() < _router.view_of(ScreenId.Value.NOTICE).get_index(),
		"and in front")
