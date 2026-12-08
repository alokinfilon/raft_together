class_name ResetProgressFlow
extends RefCounted
## Erasing progress takes two yes answers. A save from a newer version is never erased.

var _profile: ProfileRepository
var _prompts: ScreenPrompts


func _init(profile: ProfileRepository, prompts: ScreenPrompts) -> void:
	_profile = profile
	_prompts = prompts


func is_offered() -> bool:
	return _profile.status != ProfileStatus.Value.READ_ONLY


func start() -> void:
	if is_offered():
		_prompts.confirm("reset.first", _ask_again)


func _ask_again() -> void:
	_prompts.confirm("reset.second", _erase)


func _erase() -> void:
	if not _profile.reset():
		_prompts.notice("reset.failed")
