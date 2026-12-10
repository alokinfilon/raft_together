extends SceneTree
## Builds a level's scenery into its own scene (docs/level-scenery-plan.md):
##   godot --path . --script res://tools/dress_level.gd -- greybox_01 [seed]
## Run it with a window: a headless engine does not keep MultiMesh positions.
## Writes scenes/scenery/scenery_<name>.scn. The level instances it once as a node "Scenery".

const Builder := preload("levels/scenery_builder.gd")


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty() or DisplayServer.get_name() == "headless":
		push_error("give a level name, and run without --headless")
		quit(1)
		return
	var title: String = arguments[0]
	var level := (load("res://scenes/levels/level_%s.tscn" % title) as PackedScene).instantiate() as LevelRoot
	var level_seed := arguments[1].to_int() if arguments.size() > 1 else hash(title)
	var placed: Array[Dictionary] = Builder.plan(level, level_seed)
	var scenery: Node3D = Builder.bake(level, placed)
	var packed := PackedScene.new()
	DirAccess.make_dir_recursive_absolute("res://scenes/scenery")
	var path := "res://scenes/scenery/scenery_%s.scn" % title
	if packed.pack(scenery) != OK or ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("could not save " + path)
		quit(1)
		return
	print("placed %d, %d nodes, saved %s" % [placed.size(), scenery.get_child_count(), path])
	scenery.free()
	level.free()
	quit()
