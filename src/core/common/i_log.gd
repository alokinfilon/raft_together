@abstract
class_name ILog
extends RefCounted
## Logging port. Never pass personal data, device identifiers or typed text.

enum Level { VERBOSE, INFO, WARNING, ERROR }
enum Category { BOOT, FLOW, RUN, PHYSICS, SAVE, INPUT, UI, AUDIO, CONTENT, CONSENT, PERF, EVENTS }

## Check this before building a costly message.
@abstract func is_enabled(category: Category, level: Level) -> bool

@abstract func write(category: Category, level: Level, message: String) -> void


func failure(category: Category, context: String, detail: String) -> void:
	write(category, Level.ERROR, "%s: %s" % [context, detail])
