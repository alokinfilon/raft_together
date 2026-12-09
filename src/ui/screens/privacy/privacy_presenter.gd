class_name PrivacyPresenter
extends ScreenPresenter
## Shows local-only data policy and current consent status.

var _view: PrivacyScreen
var _texts: ITextSource
var _consent: IConsentService
var _router: ScreenRouter


func _init(view: PrivacyScreen, texts: ITextSource, consent: IConsentService, router: ScreenRouter) -> void:
	_view = view
	_texts = texts
	_consent = consent
	_router = router


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.POP


func enter() -> bool:
	_view.title_label.text = _texts.text_for("privacy.title")
	_view.back_button.text = _texts.text_for("privacy.back")
	_view.body_label.text = _texts.text_for("privacy.body")
	var analytics_state := _state_text(_consent.is_allowed(ConsentCategory.Value.ANALYTICS))
	var crash_state := _state_text(_consent.is_allowed(ConsentCategory.Value.CRASH_REPORTING))
	_view.analytics_label.text = "%s: %s" % [_texts.text_for("privacy.analytics"), analytics_state]
	_view.crash_label.text = "%s: %s" % [_texts.text_for("privacy.crash"), crash_state]
	_view.back_pressed.connect(_on_back)
	return true


func exit() -> void:
	_view.back_pressed.disconnect(_on_back)


func _state_text(allowed: bool) -> String:
	return _texts.text_for("privacy.on" if allowed else "privacy.off")


func _on_back() -> void:
	_router.pop()
