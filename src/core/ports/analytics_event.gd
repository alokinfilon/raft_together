class_name AnalyticsEvent
extends RefCounted
## Minimal until Phase 29. Never carries personal data.

enum Kind { APP_READY }

var kind: Kind


func _init(event_kind: Kind) -> void:
	kind = event_kind
