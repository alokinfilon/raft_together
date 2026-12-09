extends "res://tests/test_case.gd"
## Phase 31: what the Android presets declare. Backup rules are explicit (decision 0031).

const PATH := "res://export_presets.cfg"


## Each preset's header and options sections joined, keyed by its number.
func _presets() -> Array[String]:
	var by_number := {}
	var number := ""
	for line in FileAccess.get_file_as_string(PATH).split("\n"):
		if line.begins_with("[preset."):
			number = line.trim_prefix("[preset.").get_slice(".", 0).get_slice("]", 0)
		if not number.is_empty():
			by_number[number] = String(by_number.get(number, "")) + line + "\n"
	var found: Array[String] = []
	for key: String in by_number:
		if String(by_number[key]).contains("platform=\"Android\""):
			found.append(by_number[key])
	return found


func test_there_are_three_android_presets() -> void:
	equal(_presets().size(), 3, "dev, qa and release")


func test_every_preset_is_arm64_only_with_backup_off() -> void:
	for preset: String in _presets():
		check(preset.contains("architectures/arm64-v8a=true"), "arm64 is on")
		for other: String in ["armeabi-v7a", "x86", "x86_64"]:
			check(preset.contains("architectures/%s=false" % other), other + " is off")
		check(preset.contains("user_data_backup/allow=false"), "backup is off, so consent.dat, profile.sav and settings stay on the phone")


func test_the_three_variants_have_distinct_package_names() -> void:
	var names: Array[String] = []
	for preset: String in _presets():
		var start := preset.find("package/unique_name=\"")
		check(start >= 0, "has a package name")
		names.append(preset.substr(start, preset.find("\n", start) - start))
	equal(names.size(), 3, "three names")
	var seen := {}
	for one: String in names:
		seen[one] = true
	equal(seen.size(), 3, "all different, so QA and release can sit side by side")
