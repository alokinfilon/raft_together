class_name AppScope
extends RefCounted
## The application lifetime: a cancel flag and things to release, newest first, once.

var cancel := CancelFlag.new()
var bag := SubscriptionBag.new()
var _releases: Array[Callable] = []
var _disposed := false


func own(release: Callable) -> void:
	if _disposed:
		release.call()
		return
	_releases.append(release)


func dispose() -> void:
	if _disposed:
		return
	_disposed = true
	cancel.cancel()
	bag.dispose()
	while not _releases.is_empty():
		var release: Callable = _releases.pop_back()
		if release.is_valid():
			release.call()  # a failing release does not stop the others
