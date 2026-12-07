extends RefCounted
## Folder and naming rules: the GDScript form of "namespace matches folder".

const SCRIPT_ROOTS := ["src/", "tools/", "tests/"]
const DUMPING_GROUNDS := ["utils", "helpers", "misc", "managers"]


static func check(files: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	var name_pattern := RegEx.create_from_string("(?m)^class_name\\s+([A-Za-z0-9_]+)")
	var file_pattern := RegEx.create_from_string("^[a-z0-9_]+$")
	for path: String in files:
		if not (path.ends_with(".gd") or path.ends_with(".tscn")):
			continue
		if path.ends_with(".gd") and not SCRIPT_ROOTS.any(func(root: String) -> bool: return path.begins_with(root)):
			problems.append("%s: scripts belong under src, tools or tests" % path)
		if file_pattern.search(path.get_file().get_basename()) == null:
			problems.append("%s: file names are snake_case" % path)
		for folder in path.get_base_dir().split("/"):
			if folder in DUMPING_GROUNDS or (folder == "common" and not path.begins_with("src/core/common/")):
				problems.append("%s: no '%s' folder" % [path, folder])
		var found := name_pattern.search(files[path]) if path.ends_with(".gd") else null
		if found != null and found.get_string(1).to_snake_case() != path.get_file().get_basename():
			problems.append("%s: class_name %s does not match the file name" % [path, found.get_string(1)])
	return problems
