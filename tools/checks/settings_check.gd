extends RefCounted
## Project and export settings that must not drift.

const REQUIRED := {
	"run/main_scene": "\"res://scenes/bootstrap.tscn\"",
	"config/quit_on_go_back": "false",
	"renderer/rendering_method": "\"gl_compatibility\"",
	"renderer/rendering_method.mobile": "\"gl_compatibility\"",
	"common/physics_ticks_per_second": "50",
	"common/physics_interpolation": "true",
	"3d/physics_engine": "\"Jolt Physics\"",
	"common/max_physics_steps_per_frame": "5",
	"3d_physics/layer_1": "\"raft\"",
	"3d_physics/layer_2": "\"hazard\"",
	"3d_physics/layer_3": "\"pickup\"",
	"3d_physics/layer_4": "\"run_trigger\"",
	"3d_physics/layer_5": "\"environment\"",
	"3d_physics/layer_6": "\"visual\"",
	"window/handheld/orientation": "4",
	"window/energy_saving/keep_screen_on": "false",
	"locale/translations": "PackedStringArray(\"res://data/text/text.en.translation\")",
	"scaling_3d/scale": "0.8",
	"gdscript/warnings/untyped_declaration": "2",
}


static func check(files: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var project: String = files.get("project.godot", "")
	for key: String in REQUIRED:
		if not ("\n" + project).contains("\n%s=%s" % [key, REQUIRED[key]]):
			problems.append("project.godot: %s must be %s" % [key, REQUIRED[key]])
	for action: String in ["run_steer_left", "run_steer_right", "run_thrust", "run_action"]:
		if not project.contains("\n%s={" % action):
			problems.append("project.godot: input action %s is missing" % action)
	if project.contains("[autoload]"):
		problems.append("project.godot: no autoload singletons")
	if project.contains("game_dev"):
		problems.append("project.godot: game_dev belongs to export presets only")

	var presets: String = files.get("export_presets.cfg", "")
	var expected := {
		"Android dev": ["com.example.game.dev", true],
		"Android qa": ["com.example.game.qa", true],
		"Android release": ["com.example.game", false],
	}
	var found := {}
	var index := 0
	while presets.contains("[preset.%d]" % index):
		var section := presets.get_slice("[preset.%d]" % index, 1).get_slice("[preset.%d.options]" % index, 0)
		var options := presets.get_slice("[preset.%d.options]" % index, 1).get_slice("\n[preset.", 0)
		index += 1
		var name := _value(section, "name")
		if not expected.has(name):
			problems.append("export_presets.cfg: unexpected preset '%s'" % name)
			continue
		found[name] = true
		if _value(options, "package/unique_name") != expected[name][0]:
			problems.append("%s: application id must be %s" % [name, expected[name][0]])
		if ("game_dev" in _value(section, "custom_features").split(",")) != expected[name][1]:
			problems.append("%s: wrong custom_features" % name)
		if not options.contains("architectures/arm64-v8a=true") or options.contains("architectures/armeabi-v7a=true") \
				or options.contains("architectures/x86=true") or options.contains("architectures/x86_64=true"):
			problems.append("%s: arm64-v8a only" % name)
		if not options.contains("user_data_backup/allow=false"):
			problems.append("%s: Android backup stays off (decision 0013)" % name)
		for line in options.split("\n"):
			if line.begins_with("permissions/") and not (line.ends_with("=false") or line.ends_with("=PackedStringArray()")):
				problems.append("%s: no permissions (%s)" % [name, line])
		for excluded: String in ["src/dev/*", "src/boot/dev_seam/*"]:
			if not expected[name][1] and not _value(section, "exclude_filter").contains(excluded):
				problems.append("%s: must exclude %s" % [name, excluded])
	for name: String in expected:
		if not found.has(name):
			problems.append("export_presets.cfg: preset '%s' is missing" % name)
	return problems


static func _value(block: String, key: String) -> String:
	for line in block.split("\n"):
		if line.begins_with(key + "="):
			return line.substr(key.length() + 1).strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""
