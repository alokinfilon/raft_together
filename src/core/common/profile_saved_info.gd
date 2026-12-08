class_name ProfileSavedInfo
extends RefCounted
## Payload of AppEvents.profile_saved. Phase 13 adds why it was saved.

var success: bool


func _init(saved: bool) -> void:
	success = saved
