extends "res://tests/test_case.gd"
## Phase 32: release holds no development tool. Decision 0032.

const ProjectFiles := preload("res://tools/checks/project_files.gd")
const DEV_PLACES := ["res://src/dev", "res://src/boot/dev_seam", "res://tests/"]


func _offenders(files: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for path: String in files:
		if path.begins_with("tests/") or path.begins_with("src/dev/") or path.begins_with("src/boot/dev_seam/") \
				or path.begins_with("tools/"):
			continue
		if not (path.ends_with(".tscn") or path.ends_with(".tres")):
			continue
		for place: String in DEV_PLACES:
			if String(files[path]).contains(place):
				found.append("%s reaches %s" % [path, place])
	return found


func test_no_scene_or_resource_reaches_a_development_tool() -> void:
	equal(_offenders(ProjectFiles.read()), PackedStringArray(), "scenes and resources")


func test_the_scan_catches_a_seeded_violation() -> void:
	var seeded := {"scenes/x.tscn": "[ext_resource path=\"res://src/dev/menu/debug_menu.gd\"]",
		"scenes/y.tres": "path=\"res://tests/support/doubles.gd\"", "scenes/ok.tscn": "path=\"res://src/ui/a.gd\""}
	equal(_offenders(seeded).size(), 2, "both seeded files, not the clean one")


func test_the_release_preset_leaves_out_every_development_folder() -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	var release := ""
	for line: String in text.split("\n"):
		if line.begins_with("exclude_filter="):
			release = line
	for folder: String in ["tools/*", "docs/*", "tests/*", "src/dev/*", "src/boot/dev_seam/*"]:
		check(release.contains(folder), "the last preset (release) leaves out " + folder)
