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
	_view.analytics_check.text = _texts.text_for("privacy.analytics")
	_view.crash_check.text = _texts.text_for("privacy.crash")
	_view.analytics_check.set_pressed_no_signal(_consent.is_allowed(ConsentCategory.Value.ANALYTICS))
	_view.crash_check.set_pressed_no_signal(_consent.is_allowed(ConsentCategory.Value.CRASH_REPORTING))
	_view.back_pressed.connect(_on_back)
	_view.analytics_toggled.connect(_on_analytics)
	_view.crash_toggled.connect(_on_crash)
	return true


func exit() -> void:
	_view.back_pressed.disconnect(_on_back)
	_view.analytics_toggled.disconnect(_on_analytics)
	_view.crash_toggled.disconnect(_on_crash)


func _on_analytics(allowed: bool) -> void:
	_consent.set_allowed(ConsentCategory.Value.ANALYTICS, allowed)


func _on_crash(allowed: bool) -> void:
	_consent.set_allowed(ConsentCategory.Value.CRASH_REPORTING, allowed)


func _on_back() -> void:
	_router.pop()
