class_name PrivacyPresenter
extends ScreenPresenter
## Shows the local-only data policy. No choices are offered until a vendor is approved (Phase 29).

var _view: PrivacyScreen
var _texts: ITextSource
var _router: ScreenRouter


func _init(view: PrivacyScreen, texts: ITextSource, router: ScreenRouter) -> void:
	_view = view
	_texts = texts
	_router = router


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.POP


func enter() -> bool:
	_view.title_label.text = _texts.text_for("privacy.title")
	_view.back_button.text = _texts.text_for("privacy.back")
	_view.body_label.text = _texts.text_for("privacy.body")
	_view.back_pressed.connect(_on_back)
	return true


func exit() -> void:
	_view.back_pressed.disconnect(_on_back)


func _on_back() -> void:
	_router.pop()
