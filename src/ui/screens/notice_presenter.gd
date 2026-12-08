class_name NoticePresenter
extends ScreenPresenter

var _view: NoticeScreen
var _texts: ITextSource
var _prompts: ScreenPrompts


func _init(view: NoticeScreen, texts: ITextSource, prompts: ScreenPrompts) -> void:
	_view = view
	_texts = texts
	_prompts = prompts


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CUSTOM


func enter() -> bool:
	if _prompts.current == null:
		return false
	_view.message_label.text = _texts.text_for(_prompts.current.key)
	_view.ok_button.text = _texts.text_for("common.ok")
	_view.ok_pressed.connect(handle_back)
	return true


func exit() -> void:
	_view.ok_pressed.disconnect(handle_back)


## OK and back both mean it has been seen.
func handle_back() -> void:
	_prompts.answer(true)
