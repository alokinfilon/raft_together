class_name HomePresenter
extends ScreenPresenter
## Title, Play, and the marker for a save this version may not write.

var _view: HomeScreen
var _texts: ITextSource
var _router: ScreenRouter
var _reset: ResetProgressFlow


func _init(view: HomeScreen, texts: ITextSource, router: ScreenRouter, reset: ResetProgressFlow) -> void:
	_view = view
	_texts = texts
	_router = router
	_reset = reset


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CONFIRM_QUIT


func enter() -> bool:
	_view.title_label.text = _texts.text_for("menu.title")
	_view.play_button.text = _texts.text_for("menu.play")
	# temporary: reset moves into Settings in Phase 18
	_view.reset_button.text = _texts.text_for("home.reset")
	_view.reset_button.visible = _reset.is_offered()
	_view.read_only_label.text = _texts.text_for("home.read_only")
	_view.read_only_label.visible = not _reset.is_offered()
	_view.play_pressed.connect(_on_play)
	_view.reset_pressed.connect(_reset.start)
	return true


func exit() -> void:
	_view.play_pressed.disconnect(_on_play)
	_view.reset_pressed.disconnect(_reset.start)


func _on_play() -> void:
	_router.push(ScreenId.Value.LEVEL_SELECT)
