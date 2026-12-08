extends RefCounted
## The banned call list, in Godot terms. An exception needs this on the same line:
##   # banned-ok: reason (reviewer: name)

const SourceText := preload("source_text.gd")

## [pattern, what to do instead, where it is allowed, optionally true to look inside strings]
const RULES := [
	["\\b(find_child|find_children|find_parent|get_nodes_in_group|get_first_node_in_group)\\s*\\(", "pass explicit references", []],
	["[\"']/root|\\$/root|\\.root\\.get_node", "pass explicit references", [], true],
	["^\\s*static\\s+var\\b", "no static mutable state; use a scope", ["src/core/common/diagnostics.gd"]],
	["\\bregister_singleton\\s*\\(|\\bget_instance\\s*\\(\\s*\\)", "no singletons", []],
	["(?<![\\w.])load\\s*\\(|ResourceLoader\\.load", "preload, or the content provider", ["src/systems/content/", "src/boot/root/app_root.gd", "src/boot/dev_seam/dev_access.gd"]],
	["\\bEngine\\.time_scale\\s*=|\\.paused\\s*=(?!=)|set_bus_mute\\s*\\(", "use pause holds", ["src/systems/platform/pause_service.gd"]],
	["max_fps\\s*=|window_set_vsync_mode|screen_set_keep_on|physics_ticks_per_second\\s*=|scaling_3d_scale\\s*=", "platform policy owns this", ["src/systems/platform/platform_policy.gd"]],
	["\\bInput\\s*\\.", "control reaches the game as RaftIntent only", ["src/systems/input/", "src/ui/widgets/", "src/dev/"]],
	["^func\\s+_physics_process\\b", "only the run ticker steps gameplay", ["src/gameplay/run/run_ticker.gd"]],
	["\\bConfigFile\\b", "use the settings store", ["src/systems/persistence/"]],
	["\\bJSON\\b", "only systems serialise", ["src/systems/"]],
	["(?<![\\w.])(print|printerr|print_rich|push_error|push_warning)\\s*\\(", "use ILog", ["src/systems/platform/engine_log_sink.gd", "src/dev/"]],
	["\\bget_camera_3d\\s*\\(", "inject the camera", []],
	["\\.instantiate\\s*\\(", "run objects come from the composer or a pool",
		["src/gameplay/run/run_composer.gd", "src/gameplay/pooling/actor_pool.gd", "src/boot/", "src/ui/", "src/dev/"]],
	["\\b(change_scene_to_file|change_scene_to_packed|reload_current_scene|unload_current_scene)\\s*\\(", "only scene flow changes scenes", ["src/boot/flow/scene_flow.gd", "src/boot/flow/play_any_scene_hook.gd"]],
	["\\.(call|call_deferred|connect|emit_signal)\\s*\\(\\s*[&^]?[\"']|\\bcall_group\\s*\\(|(?<![\\w.])(call_deferred|emit_signal)\\s*\\(\\s*[&^]?[\"']", "refer to methods and signals directly",
		["src/core/common/subscription_bag.gd"]],  # holds anything with dispose(); GDScript has no interfaces
	["(?<![\\w.])(randi|randf|randi_range|randf_range)\\s*\\(|\\brandomize\\s*\\(", "inject a seeded generator", ["src/systems/", "src/ui/", "src/dev/"]],
	["^class_name\\s+\\w*(Manager|Helper|Utils)\\b", "name the one decision the class owns", []],
	["\\bDiagnostics\\.assign\\s*\\(", "only boot assigns the sink", ["src/boot/"]],
]


static func check(files: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var compiled: Array = []
	for rule: Array in RULES:
		compiled.append([RegEx.create_from_string(rule[0]), rule[1], rule[2], rule.size() > 3])
	var excuse := RegEx.create_from_string("#\\s*banned-ok:\\s*\\S.*\\(reviewer:\\s*\\S+.*\\)")
	for path: String in files:
		if not (path.begins_with("src/") and path.ends_with(".gd")):
			continue
		var lines: PackedStringArray = files[path].split("\n")
		for number in lines.size():
			var code: String = SourceText.code(lines[number], true)
			var with_strings: String = SourceText.code(lines[number], false)
			for rule: Array in compiled:
				var found: RegExMatch = rule[0].search(with_strings if rule[3] else code)
				if found == null or _allowed(path, rule[2]) or excuse.search(lines[number]) != null:
					continue
				problems.append("%s:%d: banned '%s': %s" % [path, number + 1, found.get_string().strip_edges(), rule[1]])
	return problems


static func _allowed(path: String, places: Array) -> bool:
	for place: String in places:
		if path == place or (place.ends_with("/") and path.begins_with(place)):
			return true
	return false
