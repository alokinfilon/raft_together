class_name ConfirmPresenter
extends ScreenPresenter

var _view: ConfirmScreen
var _texts: ITextSource
var _prompts: ScreenPrompts


func _init(view: ConfirmScreen, texts: ITextSource, prompts: ScreenPrompts) -> void:
	_view = view
	_texts = texts
	_prompts = prompts


## Back means No.
func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CUSTOM


func enter() -> bool:
	if _prompts.current == null:
		return false
	_view.message_label.text = _texts.text_for(_prompts.current.key)
	_view.yes_button.text = _texts.text_for("common.yes")
	_view.no_button.text = _texts.text_for("common.no")
	_view.yes_pressed.connect(_answer.bind(true))
	_view.no_pressed.connect(_answer.bind(false))
	_view.no_button.grab_focus()
	return true


func exit() -> void:
	_view.yes_pressed.disconnect(_answer)
	_view.no_pressed.disconnect(_answer)


func handle_back() -> void:
	_answer(false)


func _answer(yes: bool) -> void:
	_prompts.answer(yes)
