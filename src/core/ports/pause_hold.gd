class_name PauseHold
extends RefCounted
## One reason to stay paused. Whoever acquired it disposes it; twice is harmless.

var reason: PauseReason.Value
var _release: Callable


func _init(why: PauseReason.Value, release: Callable) -> void:
	reason = why
	_release = release


func dispose() -> void:
	if not _release.is_valid():
		return
	var release := _release
	_release = Callable()
	release.call(self)
