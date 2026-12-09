class_name SettingKeys
extends RefCounted
## The one list of setting keys.


static func audio_mute() -> SettingKey:
	return SettingKey.new(&"settings.audio.mute", false)


static func controls_swapped() -> SettingKey:
	return SettingKey.new(&"settings.controls.swapped", false)


static func controls_scale() -> SettingKey:
	return SettingKey.new(&"settings.controls.scale", 1.0, 0.75, 1.5)


static func high_fps() -> SettingKey:
	return SettingKey.new(&"settings.display.high_fps", false)
