extends "res://tests/test_case.gd"
## Runs every check over the real project, and proves each one catches what it should.

const ProjectFiles := preload("res://tools/checks/project_files.gd")
const LayerCheck := preload("res://tools/checks/layer_check.gd")
const BannedScan := preload("res://tools/checks/banned_scan.gd")
const EventRules := preload("res://tools/checks/event_rules.gd")
const FolderCheck := preload("res://tools/checks/folder_check.gd")
const SettingsCheck := preload("res://tools/checks/settings_check.gd")


func _clean(problems: PackedStringArray, name: String) -> void:
	check(problems.is_empty(), name + ": " + " | ".join(problems))


func _caught(problems: PackedStringArray, words: String, name: String) -> void:
	check(problems.size() > 0 and " ".join(problems).contains(words),
		"%s was not caught: %s" % [name, problems])


func test_project_follows_the_layer_rules() -> void:
	var files := ProjectFiles.read()
	check(files.has("src/core/common/event_signal.gd"), "the project was read")
	_clean(LayerCheck.check(files), "layers")


func test_project_has_no_banned_call() -> void:
	_clean(BannedScan.check(ProjectFiles.read()), "banned calls")


func test_project_folders_and_names_agree() -> void:
	_clean(FolderCheck.check(ProjectFiles.read()), "folders")


func test_project_settings_are_as_required() -> void:
	_clean(SettingsCheck.check(ProjectFiles.read()), "settings")


func test_forbidden_references_are_caught() -> void:
	var files := {
		"src/systems/platform/thing.gd": "class_name Thing\nextends RefCounted\n",
		"src/gameplay/run/a.gd": "var x := Thing.new()\n",
		"src/ui/b.gd": "const T := preload(\"res://src/systems/platform/thing.gd\")\n",
		"src/gameplay/run/c.tscn": "[ext_resource path=\"res://src/ui/b.gd\"]\n",
	}
	var problems := LayerCheck.check(files)
	_caught(problems, "gameplay may not use systems", "class name use")
	_caught(problems, "ui may not use systems", "preload")
	_caught(problems, "gameplay may not use ui", "scene reference")


func test_engine_use_in_core_is_caught() -> void:
	_caught(LayerCheck.check({"src/core/run/a.gd": "extends Node\n"}), "may not extend Node", "extends")
	_caught(LayerCheck.check({"src/core/run/a.gd": "var t := Time.get_ticks_msec()\n"}), "Time", "singleton")
	_caught(LayerCheck.check({"src/core/run/a.gd": "var r := randf()\n"}), "randf", "random")
	for type: String in ["Timer", "Area3D", "RigidBody3D", "ResourceSaver"]:
		_caught(LayerCheck.check({"src/core/run/a.gd": "var t: %s\n" % type}), type, type)
	for path: String in ["../ui/b.gd", "uid://abc"]:
		_caught(LayerCheck.check({"src/core/run/a.gd": "const T := preload(\"%s\")\n" % path}), "same-folder", path)
	_clean(LayerCheck.check({"src/core/run/a.gd": "extends RefCounted\n# Time.get_ticks_msec()\nvar s := \"print(\"\n"}),
		"comments and strings")


func test_banned_calls_are_caught() -> void:
	var samples := {
		"find_child(": "var n := find_child(\"A\")",
		"/root": "var n := get_node(\"/root/Main\")",
		"static var": "static var instance: Node",
		"load": "var r := load(\"res://a.tres\")",
		"paused": "get_tree().paused = true",
		"max_fps": "Engine.max_fps = 30",
		"print": "print(\"x\")",
		"change_scene": "get_tree().change_scene_to_file(\"res://a.tscn\")",
		"call_deferred": "call_deferred(\"go\")",
		"connect": "button.connect(\"pressed\", go)",
		"call(": "thing.call(&\"go\")",
		"instantiate": "var n := scene.instantiate()",
		"randf": "var r := randf()",
		"Manager": "class_name SaveManager",
		"Diagnostics.assign": "Diagnostics.assign(sink)",
	}
	for words: String in samples:
		_caught(BannedScan.check({"src/gameplay/a.gd": samples[words] + "\n"}), words, words)


func test_banned_scan_allows_owners_excuses_and_lookalikes() -> void:
	_clean(BannedScan.check({
		"src/systems/platform/pause_service.gd": "tree.paused = true\n",
		"src/gameplay/a.gd": "if tree.paused == true:\n\tpass\nprofile.load()\npreload(\"res://a.gd\")\n# print(1)\nvar s := \"randf()\"\n",
		"src/gameplay/c.gd": "var r := dice.randf_range(0.0, 1.0)" + char(10),
		"src/gameplay/b.gd": "print(1)  # banned-ok: one-off probe (reviewer: sam)\n",
	}), "allowed lines")
	_caught(BannedScan.check({"src/gameplay/b.gd": "print(1)  # banned-ok: no reviewer\n"}), "print", "excuse without reviewer")


func test_project_events_follow_the_rules() -> void:
	_clean(EventRules.check(ProjectFiles.read()), "events")


func test_broken_event_use_is_caught() -> void:
	_caught(EventRules.check({"scenes/a.tscn": "[connection signal=\"pressed\" from=\"B\" to=\".\" method=\"go\"]\n"}),
		"not in the editor", "wired in the editor")
	_caught(EventRules.check({"src/gameplay/a.gd": "signal save_requested\n"}), "only views", "signal outside a view")
	_caught(EventRules.check({"src/gameplay/a.gd": "\tevents.hazard_hit.subscribe(_on_hit)\n"}), "in a bag", "thrown away")
	_clean(EventRules.check({"src/gameplay/a.gd": "\tbag.add(events.hazard_hit.subscribe(_on_hit))\n",
		"src/ui/b.gd": "signal pressed_once\n"}), "allowed")


func test_wrong_names_and_places_are_caught() -> void:
	_caught(FolderCheck.check({"scenes/a.gd": ""}), "belong under", "script outside")
	_caught(FolderCheck.check({"src/ui/BadName.gd": ""}), "snake_case", "file name")
	_caught(FolderCheck.check({"src/ui/a.gd": "class_name Other\n"}), "does not match", "class name")
	_caught(FolderCheck.check({"src/ui/utils/a.gd": ""}), "no 'utils' folder", "dumping ground")


func test_settings_drift_is_caught() -> void:
	var files := ProjectFiles.read()
	var changed := files.duplicate()
	changed["project.godot"] = files["project.godot"] + "\n[autoload]\nGame=\"*res://a.gd\"\n; game_dev\n"
	_caught(SettingsCheck.check(changed), "autoload", "autoload")
	_caught(SettingsCheck.check(changed), "game_dev", "dev feature")
	changed = files.duplicate()
	changed["export_presets.cfg"] = files["export_presets.cfg"].replace("arm64-v8a=true", "arm64-v8a=false")
	_caught(SettingsCheck.check(changed), "arm64", "architecture")
	changed["export_presets.cfg"] = files["export_presets.cfg"] + "permissions/internet=true\n"
	_caught(SettingsCheck.check(changed), "no permissions", "permission")
	changed["export_presets.cfg"] = files["export_presets.cfg"].replace(", src/dev/*", "")
	_caught(SettingsCheck.check(changed), "src/dev", "dev code in release")
