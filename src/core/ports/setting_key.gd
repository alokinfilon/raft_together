class_name SettingKey
extends RefCounted
## A setting's name, default and allowed range. Declared only in SettingKeys.

var name: StringName
var default_value: Variant
var _minimum: Variant
var _maximum: Variant


func _init(setting: StringName, fallback: Variant, minimum: Variant = null,
		maximum: Variant = null) -> void:
	name = setting
	default_value = fallback
	_minimum = minimum
	_maximum = maximum


func accepts(value: Variant) -> bool:
	if typeof(value) != typeof(default_value):
		return false
	return (_minimum == null or value >= _minimum) and (_maximum == null or value <= _maximum)
