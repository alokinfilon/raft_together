extends ILog

var lines := PackedStringArray()
var levels: Array[ILog.Level] = []


func is_enabled(_category: ILog.Category, _level: ILog.Level) -> bool:
	return true


func write(_category: ILog.Category, level: ILog.Level, message: String) -> void:
	lines.append(message)
	levels.append(level)
