class_name AnalyticsEvent
extends RefCounted
## One thing that may be counted, when the player allows it. Four fields and no more.
## Never carried: a run id, any identifier of the device or the person, account, name, typed text,
## location, age, timestamps of the person, file paths (decision 0029).

enum Kind {
	APP_READY, RUN_STARTED, RUN_FINISHED, CHECKPOINT_REACHED, LOAD_FAILED, SAVE_RECOVERED, SETTINGS_CHANGED,
}

var kind: Kind
## A level id or a setting id; empty when the kind has none.
var content_id: String
## A small code or count; what it means depends on the kind.
var value: int
var duration_ms: int


func _init(event_kind: Kind, id: String = "", amount: int = 0, duration: int = 0) -> void:
	kind = event_kind
	content_id = id
	value = amount
	duration_ms = duration
