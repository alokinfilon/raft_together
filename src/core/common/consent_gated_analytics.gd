class_name ConsentGatedAnalytics
extends IAnalytics
## Forwards only while analytics consent is granted. Denied events are dropped, never queued.

var _inner: IAnalytics
var _consent: IConsentService


func _init(inner: IAnalytics, consent: IConsentService) -> void:
	_inner = inner
	_consent = consent


func track(event: AnalyticsEvent) -> void:
	if _consent.is_allowed(ConsentCategory.Value.ANALYTICS):
		_inner.track(event)
