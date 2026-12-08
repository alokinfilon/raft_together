extends "res://tests/test_case.gd"
## The text table checks over the project, each one failing on something broken, and what
## the game then shows.

const UiRules := preload("res://tools/checks/ui_rules.gd")
const ProjectFiles := preload("res://tools/checks/project_files.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")


func _table() -> String:
	return FileAccess.get_file_as_string("res://" + UiRules.TABLE)


func _level_names() -> PackedStringArray:
	var keys := PackedStringArray()
	for level in (load("res://data/catalogue/game_catalogue.tres") as GameCatalogue).levels:
		keys.append(level.name_key)
	return keys


func _caught(problems: PackedStringArray, words: String) -> void:
	check(" | ".join(problems).contains(words), "expected '%s', got %s" % [words, problems])


func test_every_text_used_is_in_the_table() -> void:
	var files := ProjectFiles.read()
	check(files.has("scenes/ui/placeholder_menu.tscn"), "the project was read")
	equal(UiRules.check(files, _table(), _level_names()), PackedStringArray(), "clean")


func test_a_bad_table_is_caught() -> void:
	var problems := PackedStringArray()
	UiRules.read_table("key,english\n", problems)
	_caught(problems, "first line")
	for bad: String in ["Menu.Play,Play", "menu,Play", "a.b,", "a.b,one, two", "a.b,x\na.b,y"]:
		problems = PackedStringArray()
		UiRules.read_table("keys,en\n" + bad, problems)
		check(problems.size() == 1, "'%s' gave %s" % [bad, problems])


func test_missing_and_literal_texts_are_caught() -> void:
	var table := "keys,en\nmenu.play,Play\n"
	_caught(UiRules.check({"src/ui/a.gd": "text_for(\"menu.gone\")"}, table), "no text for menu.gone")
	_caught(UiRules.check({"scenes/ui/a.tscn": "text = \"Click me\""}, table), "not a text key")
	_caught(UiRules.check({}, table, PackedStringArray(["level.x.name"])), "level.x.name")
	equal(UiRules.check({"src/ui/a.gd": "text_for(\"menu.play\"); \"a.tscn\"",
		"scenes/ui/a.tscn": "text = \"menu.play\"", "scenes/other.tscn": "text = \"Debug\""}, table),
		PackedStringArray(), "allowed")


func test_the_game_shows_words_and_reports_a_missing_key_once() -> void:
	var log := RecordingLog.new()
	var texts := EngineTextSource.new(log)
	equal(texts.text_for("menu.play"), "Play", "from the table")
	var table := UiRules.read_table(_table(), PackedStringArray())
	for key: String in table:
		equal(texts.text_for(key), table[key], "imported: " + key)
	equal([texts.text_for("menu.absent"), texts.text_for("menu.absent")], ["menu.absent", "menu.absent"], "the key")
	equal(log.lines.size(), 1, "said once")
