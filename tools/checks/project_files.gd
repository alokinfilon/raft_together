extends RefCounted
## Reads the project's text files as {path: content}. Paths are relative to res://.

const KINDS := ["gd", "tscn", "tres", "godot", "cfg"]


static func read(root: String = "res://") -> Dictionary:
	var files := {}
	_walk(root, root, files)
	return files


static func _walk(root: String, folder: String, files: Dictionary) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in KINDS:
			var path := folder.path_join(file)
			files[path.trim_prefix(root)] = FileAccess.get_file_as_string(path)
	for child in DirAccess.get_directories_at(folder):
		var path := folder.path_join(child)
		if child.begins_with(".") or FileAccess.file_exists(path.path_join(".gdignore")) \
				or FileAccess.file_exists(path.path_join("project.godot")):
			continue
		_walk(root, path, files)
