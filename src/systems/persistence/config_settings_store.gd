class_name ConfigSettingsStore
extends ISettingsStore
## Preferences in settings.cfg. An empty path keeps them in memory only.

const SECTION := "settings"
const SafeWrite := preload("safe_write.gd")

var _path: String
var _events: AppEvents
var _log: ILog
var _config := ConfigFile.new()
var _dirty := false


func _init(path: String, events: AppEvents, log: ILog) -> void:
	_path = path
	_events = events
	_log = log


func open() -> bool:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return true
	if _config.load(_path) == OK:
		return true
	_config = ConfigFile.new()
	_log.write(ILog.Category.SAVE, ILog.Level.WARNING, "Settings unreadable, defaults used")
	return false


func get_value(key: SettingKey) -> Variant:
	var stored: Variant = _config.get_value(SECTION, key.name, key.default_value)
	return stored if key.accepts(stored) else key.default_value


func set_value(key: SettingKey, value: Variant) -> void:
	if not key.accepts(value):
		_log.failure(ILog.Category.SAVE, "settings", "%s refused a value" % key.name)
		return
	if get_value(key) == value:
		return
	_config.set_value(SECTION, key.name, value)
	_dirty = true
	_events.settings_changed.publish(SettingChange.new(key.name))


func flush() -> bool:
	if not _dirty or _path.is_empty():
		return true
	if not SafeWrite.replace(_path, _config.encode_to_text().to_utf8_buffer()):
		_log.failure(ILog.Category.SAVE, "settings", "not saved")
		return false
	_dirty = false
	return true
