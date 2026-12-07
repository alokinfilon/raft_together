class_name RunRequest
extends RefCounted
## Phases 7 and 9 add the rules and the level.

var level_id: String
## Chosen by boot.
var intent: IIntentSource


func _init(level: String, source: IIntentSource) -> void:
	level_id = level
	intent = source
