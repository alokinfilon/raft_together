class_name PausePresenter
extends ScreenPresenter
## Owns the USER_MENU hold from the moment the menu is up until it leaves.

var _view: PauseScreen
var _texts: ITextSource
var _pause: IPauseService
var _commands: AppCommands
var _prompts: ScreenPrompts
var _router: ScreenRouter
var _resume_seconds: float
var _hold: PauseHold


func _init(view: PauseScreen, texts: ITextSource, pause: IPauseService, commands: AppCommands,
		prompts: ScreenPrompts, router: ScreenRouter, resume_seconds: float) -> void:
	_view = view
	_texts = texts
	_pause = pause
	_commands = commands
	_prompts = prompts
	_router = router
	_resume_seconds = resume_seconds


## Back resumes, or stops the count and shows the buttons again.
func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CUSTOM


func enter() -> bool:
	_hold = _pause.acquire(PauseReason.Value.USER_MENU)
	_view.title_label.text = _texts.text_for("pause.title")
	_view.resume_button.text = _texts.text_for("pause.resume")
	_view.retry_button.text = _texts.text_for("pause.retry")
	_view.home_button.text = _texts.text_for("pause.home")
	_view.show_buttons()
	_view.resume_pressed.connect(_resume)
	_view.retry_pressed.connect(_commands.retry)
	_view.home_pressed.connect(_ask_to_leave)
	_view.countdown_finished.connect(_leave)
	return true


func exit() -> void:
	_view.resume_pressed.disconnect(_resume)
	_view.retry_pressed.disconnect(_commands.retry)
	_view.home_pressed.disconnect(_ask_to_leave)
	_view.countdown_finished.disconnect(_leave)
	_view.show_buttons()
	_hold.dispose()


func handle_back() -> void:
	if _view.is_counting():
		_view.show_buttons()
	else:
		_resume()


func _resume() -> void:
	if _resume_seconds <= 0.0:
		_leave()
	else:
		_view.start_countdown(_resume_seconds)


func _leave() -> void:
	_router.remove(ScreenId.Value.PAUSE)


## A run left this way records nothing, so it is asked once.
func _ask_to_leave() -> void:
	_prompts.confirm("confirm.leave_run", _commands.go_home)
