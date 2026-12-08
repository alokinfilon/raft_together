class_name ProfileSavedInfo
extends RefCounted
## Payload of AppEvents.profile_saved, after every write attempt.

var success: bool
var reason: CommitReason.Value


func _init(saved: bool, why: CommitReason.Value) -> void:
	success = saved
	reason = why
