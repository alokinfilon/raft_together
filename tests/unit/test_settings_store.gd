extends "res://tests/test_case.gd"
## Preferences and consent: kept apart from progress, and defaulting when they cannot be read.

const RecordingLog := preload("res://tests/support/recording_log.gd")

var _log := RecordingLog.new()


func _path(name: String) -> String:
	DirAccess.make_dir_recursive_absolute("user://test-settings")
	var path := "user://test-settings/" + name
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return path


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _store(path: String, events: AppEvents = null) -> ConfigSettingsStore:
	var store := ConfigSettingsStore.new(path, events if events != null else AppEvents.new(_log), _log)
	store.open()
	return store


func test_a_setting_survives_a_restart_and_is_announced_once() -> void:
	var path := _path("a.cfg")
	var events := AppEvents.new(_log)
	var told: Array = []
	var watch := events.settings_changed.subscribe(func(change: SettingChange) -> void: told.append(change.key))
	var store := _store(path, events)
	equal(store.get_value(SettingKeys.audio_mute()), false, "default")
	store.set_value(SettingKeys.audio_mute(), true)
	store.set_value(SettingKeys.audio_mute(), true)
	check(store.flush(), "written")
	equal(told, [&"settings.audio.mute"], "once")
	equal(_store(path).get_value(SettingKeys.audio_mute()), true, "after a restart")
	watch.dispose()


func test_values_that_are_not_allowed_give_the_default() -> void:
	var path := _path("b.cfg")
	_write(path, "[settings]\n\nsettings.audio.mute=7\ntest.volume=3.5\n")
	var store := _store(path)
	var volume := SettingKey.new(&"test.volume", 1.0, 0.0, 2.0)
	equal(store.get_value(SettingKeys.audio_mute()), false, "wrong type")
	equal(store.get_value(volume), 1.0, "out of range")
	expected_errors = 0
	store.set_value(volume, 9.0)
	equal(store.get_value(volume), 1.0, "refused")


func test_an_unreadable_file_gives_defaults() -> void:
	expected_errors = 1  # the engine reports the parse error
	var path := _path("c.cfg")
	_write(path, "[x\n%%%= =\n")
	var store := ConfigSettingsStore.new(path, AppEvents.new(_log), _log)
	check(not store.open(), "reported")
	equal(store.get_value(SettingKeys.audio_mute()), false, "default")


func test_consent_is_kept_and_unreadable_means_denied() -> void:
	var path := _path("consent.dat")
	var consent := ConsentService.new(path)
	consent.set_allowed(ConsentCategory.Value.ANALYTICS, true)
	check(ConsentService.new(path).is_allowed(ConsentCategory.Value.ANALYTICS), "kept")
	check(not ConsentService.new(path).is_allowed(ConsentCategory.Value.CRASH_REPORTING), "only what was given")
	for damaged: String in ["", "{not json", "[]", "{\"policyVersion\":99,\"allowed\":[\"ANALYTICS\"]}",
			"{\"policyVersion\":1,\"allowed\":\"ANALYTICS\"}",
			"{\"policyVersion\":\"1\",\"allowed\":[\"ANALYTICS\"]}"]:
		_write(path, damaged)
		for category: int in ConsentCategory.Value.values():
			check(not ConsentService.new(path).is_allowed(category), "denied for " + damaged)
