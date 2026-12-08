@abstract
class_name ISettingsStore
extends RefCounted
## Device preferences. Progress never goes here.

## False when stored preferences exist but cannot be read; defaults are then used.
@abstract func open() -> bool

## The stored value, or the key's default when there is none or it is not allowed.
@abstract func get_value(key: SettingKey) -> Variant

@abstract func set_value(key: SettingKey, value: Variant) -> void

@abstract func flush() -> bool
