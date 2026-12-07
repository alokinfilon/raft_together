class_name Diagnostics
extends RefCounted
## The single static entry, for messages before the application is composed.
## Only src/boot may assign the sink; everything composed receives an ILog.

const EARLY_LIMIT := 16

static var _sink: ILog = null
static var _early: Array[Array] = []


static func write(category: ILog.Category, level: ILog.Level, message: String) -> void:
	if _sink != null:
		_sink.write(category, level, message)
	elif _early.size() < EARLY_LIMIT:
		_early.append([category, level, message])


static func assign(sink: ILog) -> void:
	_sink = sink
	if sink == null:
		return
	for entry in _early:
		sink.write(entry[0], entry[1], entry[2])
	_early.clear()


static func reset() -> void:
	_sink = null
	_early.clear()
