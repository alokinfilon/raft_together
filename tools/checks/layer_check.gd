extends RefCounted
## The layer boundaries (R-01 to R-04). GDScript has no assemblies, so this is the enforcement.

const SourceText := preload("source_text.gd")

## Which layers each layer may use, besides itself.
const ALLOWED := {
	"core": [],
	"gameplay": ["core"],
	"systems": ["core"],
	"ui": ["core", "gameplay"],
	"boot": ["core", "gameplay", "systems", "ui"],
	"dev": ["core", "gameplay", "ui", "boot"],
}

## The development seam is the one way into src/dev (decision 0004).
const PATH_EXCEPTIONS := ["src/boot/dev_seam/dev_access.gd"]

## Core holds rules only: no node, server, engine singleton, file, random or direct output.
const CORE_FORBIDDEN := "\\b(Node|Node2D|Node3D|Control|SceneTree|Engine|OS|Time|Input|ProjectSettings|ResourceLoader|ResourceSaver|FileAccess|DirAccess|DisplayServer|AudioServer|RenderingServer|PhysicsServer2D|PhysicsServer3D|JSON)\\b|\\b(get_tree|print|printerr|push_error|push_warning|randi|randf|randi_range|randf_range|randomize|load)\\s*\\("


static func check(files: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var classes := _classes_by_layer(files)
	var path_pattern := RegEx.create_from_string("res://src/([a-z_]+)/")
	var extends_pattern := RegEx.create_from_string("^extends\\s+([A-Za-z0-9_]+)")
	var forbidden := RegEx.create_from_string(CORE_FORBIDDEN)
	var words := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9]*\\b")
	# a path that climbs or hides behind a uid would get past the layer paths above
	var hidden := RegEx.create_from_string("\\b(?:pre)?load\\s*\\(\\s*[\"'](?:uid://|[^\"']*\\.\\./)")
	for path: String in files:
		if not path.begins_with("src/"):
			continue
		var layer := path.get_slice("/", 1)
		if not ALLOWED.has(layer):
			problems.append("%s: unknown layer folder '%s'" % [path, layer])
			continue
		var lines: PackedStringArray = files[path].split("\n")
		for number in lines.size():
			var at := "%s:%d" % [path, number + 1]
			var with_strings: String = SourceText.code(lines[number], false)
			var code: String = SourceText.code(lines[number], true)
			for found in path_pattern.search_all(with_strings):
				if path in PATH_EXCEPTIONS and found.get_string(1) == "dev":
					continue
				_reference(problems, at, layer, found.get_string(1), found.get_string())
			if not path.ends_with(".gd"):
				continue
			if hidden.search(with_strings) != null:
				problems.append("%s: load by a res:// or same-folder path" % at)
			for found in words.search_all(code):
				var name := found.get_string()
				if classes.has(name):
					_reference(problems, at, layer, classes[name], name)
			if layer == "core":
				var base := extends_pattern.search(code)
				if base != null and not (base.get_string(1) in ["RefCounted", "Resource"] \
						or classes.get(base.get_string(1)) == "core"):
					problems.append("%s: core may not extend %s" % [at, base.get_string(1)])
				var used := forbidden.search(code)
				if used != null:
					problems.append("%s: core may not use '%s'" % [at, used.get_string()])
				else:
					for found in words.search_all(code):
						var name := found.get_string()
						if Engine.has_singleton(name) or (ClassDB.class_exists(name)
								and ClassDB.is_parent_class(name, &"Node")):
							problems.append("%s: core may not use '%s'" % [at, name])
	return problems


static func _reference(problems: PackedStringArray, at: String, from: String, to: String, what: String) -> void:
	if from != to and not to in ALLOWED[from]:
		problems.append("%s: %s may not use %s (%s)" % [at, from, to, what])


static func _classes_by_layer(files: Dictionary) -> Dictionary:
	var classes := {}
	var pattern := RegEx.create_from_string("(?m)^class_name\\s+([A-Za-z0-9_]+)")
	for path: String in files:
		if path.begins_with("src/") and path.ends_with(".gd"):
			var found := pattern.search(files[path])
			if found != null:
				classes[found.get_string(1)] = path.get_slice("/", 1)
	return classes
