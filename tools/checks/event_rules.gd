extends RefCounted
## Events stay facts with an owner: no wiring made in the editor, engine signals declared
## only by views, and no subscription whose handle is thrown away.

const SourceText := preload("source_text.gd")
const SIGNAL_LAYERS := ["src/ui/", "src/dev/"]


static func check(files: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var declared := RegEx.create_from_string("^\\s*signal\\s+\\w+")
	var discarded := RegEx.create_from_string("^\\s*[\\w.\\[\\]]+\\.subscribe\\s*\\(")
	for path: String in files:
		var scene := path.ends_with(".tscn")
		if not scene and not (path.begins_with("src/") and path.ends_with(".gd")):
			continue
		var lines: PackedStringArray = files[path].split("\n")
		for number in lines.size():
			var at := "%s:%d" % [path, number + 1]
			if scene:
				if lines[number].begins_with("[connection "):
					problems.append("%s: connect signals in code, not in the editor" % at)
				continue
			var code: String = SourceText.code(lines[number], true)
			if declared.search(code) != null and not SIGNAL_LAYERS.any(
					func(layer: String) -> bool: return path.begins_with(layer)):
				problems.append("%s: only views declare engine signals; use an EventSignal" % at)
			if discarded.search(code) != null:
				problems.append("%s: keep the subscription, in a bag" % at)
	return problems
