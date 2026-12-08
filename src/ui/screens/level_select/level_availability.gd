class_name LevelAvailability
extends RefCounted
## Whether a level may be played. Every level is open until Phase 26 gives the rule.


func is_open(_level_id: String) -> bool:
	return true
