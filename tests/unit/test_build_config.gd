extends "res://tests/test_case.gd"

const PATH := "res://data/config/build_config.tres"


func test_lines_the_build_script_stamps_exist() -> void:
	var text := FileAccess.get_file_as_string(PATH)
	for property: String in ["channel", "log_level", "version", "commit"]:
		check(text.contains("\n%s = " % property), "build_config.tres has no '%s' line" % property)
	var config := load(PATH) as BuildConfig
	check(config != null, "the resource loads")


func test_bootstrap_scene_has_every_reference() -> void:
	var scene := load("res://scenes/bootstrap.tscn") as PackedScene
	var root := scene.instantiate() as AppRoot
	for property: String in ["build_config", "world", "shell_camera", "menu", "overlay", "error_panel", "hud", "catalogue", "screens_layer", "popups_layer", "notice_scene",
			"confirm_scene", "level_select_scene", "pause_scene", "result_scene"]:
		check(root.get(property) != null, "AppRoot.%s is not set" % property)
	root.free()


func test_unusable_deadlines_get_the_default() -> void:
	var config := BuildConfig.new()
	config.adapter = 0.0
	config.scene_load = 4.0
	var replaced: Array[StringName] = []
	var checked := config.checked(replaced)
	equal(checked.adapter, 2.0, "default")
	equal(checked.scene_load, 4.0, "a usable value stays")
	equal(replaced.size(), 1, "one replaced")
	equal(config.adapter, 0.0, "the original is not written")
