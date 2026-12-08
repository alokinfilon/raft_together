class_name LevelRecord
extends RefCounted
## What the profile holds about one level. A copy; changing it changes nothing.

var level_id: String
var completed: bool
## -1 until the level has been won.
var best_time_ms: int
var attempts: int


func _init(id: String, done: bool, best: int, tries: int) -> void:
	level_id = id
	completed = done
	best_time_ms = best
	attempts = tries
