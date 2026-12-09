extends "res://tests/test_case.gd"
## Phase 33: every unit case U-01..U-18 and game case G-01..G-16 of the testing plan has a test
## named for it (test_u04_..., test_g07_...), and every manual script D-01..D-12 is written.

const UNIT_IDS := 18
const GAME_IDS := 16
const MANUAL_IDS := 12


func _test_files(folder: String, found: Array[String]) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for child in DirAccess.get_directories_at(folder):
		_test_files(folder.path_join(child), found)


## Every "func test_xNN_" across the tests, as "xNN".
func _named_ids() -> Dictionary:
	var files: Array[String] = []
	_test_files("res://tests", files)
	var ids := {}
	for path in files:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if not line.begins_with("func test_") or line.length() < 17:
				continue
			var tag := line.substr(10, 3)
			var kind := tag.substr(0, 1)
			if (kind == "u" or kind == "g") and tag.substr(1).is_valid_int() and line.substr(13, 1) == "_":
				ids[tag] = true
	return ids


func test_every_unit_and_game_case_has_a_test() -> void:
	var ids := _named_ids()
	var missing := PackedStringArray()
	for number in range(1, UNIT_IDS + 1):
		if not ids.has("u%02d" % number):
			missing.append("U-%02d" % number)
	for number in range(1, GAME_IDS + 1):
		if not ids.has("g%02d" % number):
			missing.append("G-%02d" % number)
	equal(missing, PackedStringArray(), "ids with no test")


func test_the_scan_sees_a_named_test() -> void:
	check(_named_ids().has("u01"), "the scan finds test_u01_")
	check(not _named_ids().has("u99"), "and nothing invented")


func test_every_manual_script_is_written() -> void:
	var missing := PackedStringArray()
	for number in range(1, MANUAL_IDS + 1):
		var path := "res://docs/test-procedures/d-%02d.md" % number
		if not FileAccess.file_exists(path):
			missing.append("D-%02d" % number)
	equal(missing, PackedStringArray(), "manual scripts not written")
