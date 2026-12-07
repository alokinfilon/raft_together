class_name RunRequest
extends RefCounted
## Minimal until Phases 5, 7 and 9 add intent, rules and the level.

var level_id: String


func _init(level: String) -> void:
	level_id = level
