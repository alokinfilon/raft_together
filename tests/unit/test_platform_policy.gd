extends "res://tests/test_case.gd"
## The frame cap: 30 by default, 60 on request, put back on the way out.

const RecordingLog := preload("res://tests/support/recording_log.gd")


class Idle extends IPauseService:
	func acquire(_reason: PauseReason.Value) -> PauseHold:
		return null

	func is_paused() -> bool:
		return false

	func reasons() -> Array[int]:
		return []


var _log := RecordingLog.new()
var _before := 0


func before_each_cap() -> void:
	_before = Engine.max_fps


func _store(path: String, events: AppEvents) -> ConfigSettingsStore:
	DirAccess.make_dir_recursive_absolute("user://test-settings")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var store := ConfigSettingsStore.new(path, events, _log)
	store.open()
	return store


func test_the_cap_is_30_then_follows_the_setting_and_is_restored() -> void:
	before_each_cap()
	var events := AppEvents.new(_log)
	var store := _store("user://test-settings/policy.cfg", events)
	var policy := PlatformPolicy.new(events, Idle.new(), store)
	equal(Engine.max_fps, PlatformPolicy.FRAME_CAP, "30 by default")
	store.set_value(SettingKeys.high_fps(), true)
	equal(Engine.max_fps, PlatformPolicy.HIGH_FRAME_CAP, "60 once switched on")
	store.set_value(SettingKeys.high_fps(), false)
	equal(Engine.max_fps, PlatformPolicy.FRAME_CAP, "30 again")
	policy.dispose()
	equal(Engine.max_fps, _before, "the earlier cap is put back")


func test_a_stored_60_applies_at_the_start() -> void:
	before_each_cap()
	var events := AppEvents.new(_log)
	var store := _store("user://test-settings/policy2.cfg", events)
	store.set_value(SettingKeys.high_fps(), true)
	var policy := PlatformPolicy.new(events, Idle.new(), store)
	equal(Engine.max_fps, PlatformPolicy.HIGH_FRAME_CAP, "60 from the saved choice")
	policy.dispose()
	equal(Engine.max_fps, _before, "restored")


func test_without_a_settings_store_the_cap_is_30() -> void:
	before_each_cap()
	var policy := PlatformPolicy.new(AppEvents.new(_log), Idle.new())
	equal(Engine.max_fps, PlatformPolicy.FRAME_CAP, "30")
	policy.dispose()
