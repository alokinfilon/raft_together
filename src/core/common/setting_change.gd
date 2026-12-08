class_name SettingChange
extends RefCounted
## Payload of AppEvents.settings_changed: which setting, never its value.

var key: StringName


func _init(setting: StringName) -> void:
	key = setting
