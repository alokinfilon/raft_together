class_name EngineLogSink
extends ILog
## Writes to the engine log and keeps the last lines in memory.

var _minimum: ILog.Level
var _ring := PackedStringArray()
var _next := 0
var _count := 0
var _output: Callable


## output receives (level, line); tests replace it.
func _init(minimum: ILog.Level = ILog.Level.INFO, ring_size: int = 200, output: Callable = Callable()) -> void:
	_minimum = minimum
	_ring.resize(maxi(ring_size, 1))
	_output = output


func is_enabled(_category: ILog.Category, level: ILog.Level) -> bool:
	return level >= _minimum


func write(category: ILog.Category, level: ILog.Level, message: String) -> void:
	if not is_enabled(category, level):
		return
	var line := "[%s] %s" % [ILog.Category.keys()[category], message]
	_ring[_next] = line
	_next = (_next + 1) % _ring.size()
	_count = mini(_count + 1, _ring.size())
	if _output.is_valid():
		_output.call(level, line)
	elif level == ILog.Level.ERROR:
		push_error(line)
	elif level == ILog.Level.WARNING:
		push_warning(line)
	else:
		print(line)


## Oldest first.
func recent() -> PackedStringArray:
	var lines := PackedStringArray()
	var start := (_next - _count + _ring.size()) % _ring.size()
	for offset in _count:
		lines.append(_ring[(start + offset) % _ring.size()])
	return lines
