class_name ProfileNotices
extends RefCounted
## Which message is due when the menu first appears. Said once a session.

const BY_STATUS := {
	ProfileStatus.Value.RECOVERED_FROM_BACKUP: "save.recovered",
	ProfileStatus.Value.STARTED_FRESH: "save.started_fresh",
	ProfileStatus.Value.READ_ONLY: "save.newer_version",
}

var _profile: ProfileRepository
var _prompts: ScreenPrompts
var _given := false


func _init(profile: ProfileRepository, prompts: ScreenPrompts) -> void:
	_profile = profile
	_prompts = prompts


func show_due() -> void:
	if _given:
		return
	_given = true
	if BY_STATUS.has(_profile.status):
		_prompts.notice(BY_STATUS[_profile.status])
	elif _profile.status == ProfileStatus.Value.HEALTHY \
			and not _profile.current.has_milestone(Milestones.WELCOME_SEEN):
		_prompts.notice("welcome.message", _profile.mark_milestone.bind(Milestones.WELCOME_SEEN))
