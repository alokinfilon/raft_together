extends SceneTree
## Creates a level and adds it to the catalogue:
##   godot --headless --path . --script res://tools/new_level.gd -- <name> [length in metres]
## <name> is lower case letters, digits and underscores, for example harbour_01.

const Builder := preload("levels/level_builder.gd")
const CATALOGUE := "res://data/catalogue/game_catalogue.tres"
const REGISTER := "res://docs/asset-id-register.md"
const TEXTS := "res://data/text/text.csv"


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty() or RegEx.create_from_string("^[a-z0-9]+(_[a-z0-9]+)*$").search(arguments[0]) == null:
		_stop("give a name: lower case letters and digits, joined by single underscores")
		return
	var title: String = arguments[0]
	var length := maxf(arguments[1].to_float() if arguments.size() > 1 else 120.0, 40.0)
	var scene_path := "res://scenes/levels/level_%s.tscn" % title
	var data_path := "res://data/levels/level_%s.tres" % title
	var catalogue := load(CATALOGUE) as GameCatalogue
	var id := "level." + title.replace("_", ".")
	if FileAccess.file_exists(scene_path) or FileAccess.file_exists(data_path) \
			or catalogue.level(id) != null or id in catalogue.reserved_ids:
		_stop("'%s' exists already" % title)
		return

	var points := PackedVector2Array([Vector2(0, 10), Vector2(0, -length - 20.0)])
	var root: LevelRoot = Builder.build("Level" + title.to_pascal_case(), points, 20.0,
		[10.0 + length / 2.0], 10.0 + length)
	var definition := LevelDefinition.new()
	definition.id = id
	definition.name_key = "level.%s.name" % title
	definition.tuning = load("res://data/tuning/tuning_default.tres")
	definition.raft = load("res://data/rafts/raft_basic_01.tres")
	definition.thumbnail = load("res://art/ui/thumbnail_placeholder.png")
	definition.prefab = Builder.save(root, scene_path)
	root.free()
	if definition.prefab == null or ResourceSaver.save(definition, data_path) != OK:
		_stop("could not write the files")
		return
	definition.take_over_path(data_path)
	catalogue.levels.append(definition)
	ResourceSaver.save(catalogue, CATALOGUE)
	var register := FileAccess.get_file_as_string(REGISTER).strip_edges(false, true)
	var file := FileAccess.open(REGISTER, FileAccess.WRITE)
	file.store_string("%s\n| %s | level | %s | live |\n" % [register, id, Time.get_date_string_from_system()])
	file.close()
	var texts := FileAccess.get_file_as_string(TEXTS).strip_edges(false, true)
	var table := FileAccess.open(TEXTS, FileAccess.WRITE)
	table.store_string("%s
%s,%s
" % [texts, definition.name_key, title.capitalize()])
	table.close()
	print("Created %s, %s and added %s to the catalogue" % [scene_path, data_path, id])
	quit()


func _stop(why: String) -> void:
	print("new_level: " + why)
	quit(1)
