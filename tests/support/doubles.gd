extends RefCounted
## Fakes shared by the tests.


class SpyAnalytics extends IAnalytics:
	var tracked: Array[int] = []
	## The whole events, for tests that look at their contents.
	var events: Array[AnalyticsEvent] = []

	func track(event: AnalyticsEvent) -> void:
		tracked.append(event.kind)
		events.append(event)


class HangingCrashReporter extends ICrashReporter:
	signal never
	var starts := 0

	func start_async() -> OpStatus.Value:
		starts += 1
		await never
		return OpStatus.Value.SUCCEEDED


class BrokenCrashReporter extends ICrashReporter:
	func start_async() -> OpStatus.Value:
		var nothing: Array = []
		nothing[1] = 0
		return OpStatus.Value.SUCCEEDED


class FailingOnceTextSource extends ITextSource:
	var failed := false

	func text_for(key: String) -> String:
		if not failed:
			failed = true
			return ""
		return key


class CountingLoader extends SceneLoader:
	var inner: SceneLoader
	var loads := 0

	func _init(real: SceneLoader) -> void:
		inner = real

	func is_play_loaded() -> bool:
		return inner.is_play_loaded()

	func play_root() -> Node:
		return inner.play_root()

	func load_play_async() -> OpStatus.Value:
		loads += 1
		return await inner.load_play_async()

	func unload_play_async() -> OpStatus.Value:
		return await inner.unload_play_async()


## A load that finishes only when the test says so.
class ManualLoader extends SceneLoader:
	signal finish
	var loaded := false
	var unloads := 0

	func is_play_loaded() -> bool:
		return loaded

	func play_root() -> Node:
		return null

	func load_play_async() -> OpStatus.Value:
		await finish
		loaded = true
		return OpStatus.Value.SUCCEEDED

	func unload_play_async() -> OpStatus.Value:
		unloads += 1
		loaded = false
		return OpStatus.Value.SUCCEEDED
