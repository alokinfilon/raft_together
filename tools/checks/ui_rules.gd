extends RefCounted
## Every player-visible word comes from the text table: the table is well formed, every key
## the code, the scenes and the levels use is in it, and no screen holds literal text.

const TABLE := "data/text/text.csv"
const KEY := "^[a-z]+(\\.[a-z0-9_]+)+$"
## Where a quoted "a.b" in code is a text key.
const KEY_FOLDERS := ["src/ui/", "src/boot/"]
const NOT_KEYS := ["cfg", "dat", "gd", "tscn", "tres", "sav", "csv"]
## The scenes a player sees.
const SCREEN_SCENES := ["scenes/ui/", "scenes/bootstrap.tscn", "scenes/play.tscn"]


## {key: English text}, and what is wrong with the table in problems.
static func read_table(text: String, problems: PackedStringArray) -> Dictionary:
	var table := {}
	var pattern := RegEx.create_from_string(KEY)
	var lines := text.replace("\r", "").split("\n", false)
	if lines.is_empty() or lines[0] != "keys,en":
		problems.append("%s: the first line must be keys,en" % TABLE)
		return table
	for line in lines.slice(1):
		var comma := line.find(",")
		var key := line.substr(0, comma)
		var value := line.substr(comma + 1).strip_edges()
		if comma < 0 or pattern.search(key) == null:
			problems.append("%s: '%s' is not a key and a text" % [TABLE, line])
		elif table.has(key):
			problems.append("%s: %s is listed twice" % [TABLE, key])
		elif value.is_empty() or (value.contains(",") and not value.begins_with("\"")):
			problems.append("%s: %s needs a text, in quotes if it has a comma" % [TABLE, key])
		else:
			table[key] = value.trim_prefix("\"").trim_suffix("\"")
	return table


## files is {path: text}; extra_keys come from data, such as level names.
static func check(files: Dictionary, table_text: String, extra_keys := PackedStringArray()) -> PackedStringArray:
	var problems := PackedStringArray()
	var table := read_table(table_text, problems)
	var quoted := RegEx.create_from_string("\"([a-z]+(?:\\.[a-z0-9_]+)+)\"")
	var literal := RegEx.create_from_string("(?m)^text = \"([^\"]*)\"")
	for path: String in files:
		if path.ends_with(".gd") and KEY_FOLDERS.any(func(f: String) -> bool: return path.begins_with(f)):
			for found in quoted.search_all(files[path]):
				var key := found.get_string(1)
				if not key.get_extension() in NOT_KEYS and not table.has(key):
					problems.append("%s: no text for %s" % [path, key])
		if path.ends_with(".tscn") and SCREEN_SCENES.any(func(f: String) -> bool: return path.begins_with(f)):
			for found in literal.search_all(files[path]):
				var text := found.get_string(1)
				if not text.is_empty() and not table.has(text):
					problems.append("%s: '%s' is not a text key" % [path, text])
	for key in extra_keys:
		if not table.has(key):
			problems.append("%s: no text for %s" % [TABLE, key])
	return problems
