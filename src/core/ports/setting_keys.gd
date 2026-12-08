class_name SettingKeys
extends RefCounted
## The one list of setting keys. Phase 18 adds the rest.


static func audio_mute() -> SettingKey:
	return SettingKey.new(&"settings.audio.mute", false)
