class_name EngineTextSource
extends ITextSource
## Text from the engine's translation tables (data/text/text.csv). A key with no text is shown
## as itself and reported once.

var _log: ILog
var _missing := {}


func _init(log: ILog) -> void:
	_log = log


func text_for(key: String) -> String:
	var found := String(TranslationServer.translate(key))
	if found == key and not _missing.has(key):
		_missing[key] = true
		_log.write(ILog.Category.UI, ILog.Level.WARNING, "No text for %s" % key)
	return found
