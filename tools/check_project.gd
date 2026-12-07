extends SceneTree
## Fails if the main scene is missing or any script or scene does not load.
## Godot can export a project with a broken script, so the build runs this first.

var _failures := 0


func _initialize() -> void:
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if main_scene.is_empty() or not ResourceLoader.exists(main_scene):
		_fail("main scene is missing: '%s'" % main_scene)
	_check_folder("res://")
	print("CHECK FAILURES: %d" % _failures)
	quit(0 if _failures == 0 else 1)


func _check_folder(path: String) -> void:
	for file in DirAccess.get_files_at(path):
		var full := path.path_join(file)
		if file.ends_with(".gd"):
			var script := load(full) as GDScript
			if script == null or not script.can_instantiate():
				_fail("script does not compile: " + full)
		elif file.ends_with(".tscn"):
			var scene := load(full) as PackedScene
			if scene == null or not scene.can_instantiate():
				_fail("scene does not load: " + full)
	for folder in DirAccess.get_directories_at(path):
		var child := path.path_join(folder)
		# skip ignored folders and other Godot projects
		if folder.begins_with(".") or FileAccess.file_exists(child.path_join(".gdignore")) \
				or FileAccess.file_exists(child.path_join("project.godot")):
			continue
		_check_folder(child)


func _fail(message: String) -> void:
	printerr("CHECK FAILED: " + message)
	_failures += 1
