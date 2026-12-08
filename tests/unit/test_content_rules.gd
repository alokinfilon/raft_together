extends "res://tests/test_case.gd"
## The content checks over the real project, and each one failing on something broken.

const ContentRules := preload("res://tools/checks/content_rules.gd")
const ProjectFiles := preload("res://tools/checks/project_files.gd")
const GAME := "res://data/catalogue/game_catalogue.tres"


func _caught(problems: PackedStringArray, words: String) -> void:
	check(" | ".join(problems).contains(words), "expected '%s', got %s" % [words, problems])


func _register() -> String:
	return FileAccess.get_file_as_string("res://" + ContentRules.REGISTER)


func _all() -> Array[ContentDefinition]:
	return ContentRules.definitions("res://data")


func test_the_shipped_definitions_pass() -> void:
	var all := _all()
	check(all.size() >= 8, "definitions were found: %d" % all.size())
	equal(ContentRules.definition_problems(all, load(GAME), _register()), PackedStringArray(), "clean")


func test_every_level_has_a_picture_for_the_list() -> void:
	equal(ContentRules.menu_problems(load(GAME)), PackedStringArray(), "clean")
	_caught(ContentRules.menu_problems(load(FIXTURES)), "needs a picture")


func test_the_project_references_licences_and_images_pass() -> void:
	var files := ProjectFiles.read()
	check(files.has(ContentRules.PLAY_SCENE), "the project was read")
	equal(ContentRules.reference_problems(files, func(path: String) -> bool:
		return FileAccess.file_exists(path)), PackedStringArray(), "references")
	var assets := ContentRules.assets()
	check(assets.size() >= 1, "assets were found")
	equal(ContentRules.licence_problems(assets, FileAccess.get_file_as_string("res://" + ContentRules.LICENCES)),
		PackedStringArray(), "licences")
	for path in assets:
		if path.get_extension() in ContentRules.IMAGE_KINDS:
			var image := Image.load_from_file("res://" + path)
			equal(ContentRules.image_problems(path, FileAccess.get_file_as_string("res://%s.import" % path),
				maxi(image.get_width(), image.get_height())), PackedStringArray(), path)


func test_bad_ids_are_caught() -> void:
	var catalogue := load(GAME) as GameCatalogue
	for bad: String in ["Hazard.a", "hazard a", "hazard.big_rock", "hazard", "pickup.a.b", ""]:
		var hazard := HazardDefinition.new()
		hazard.id = bad
		check(not hazard.id_problems().is_empty(), "'%s' accepted" % bad)
	var copy := _all()
	copy.append(copy[0].duplicate())
	_caught(ContentRules.definition_problems(copy, catalogue, _register()), "also used by")
	var retired := catalogue.duplicate() as GameCatalogue
	retired.reserved_ids = PackedStringArray([_all()[0].id])
	_caught(ContentRules.definition_problems(_all(), retired, _register()), "retired and may not")
	_caught(ContentRules.definition_problems([] as Array[ContentDefinition], catalogue, ""), "no definitions")


func test_a_register_that_disagrees_is_caught() -> void:
	var catalogue := load(GAME) as GameCatalogue
	var row := "| %s | level | 2026-01-01 | %s |\n"
	_caught(ContentRules.definition_problems(_all(), catalogue, ""), "add it to")
	_caught(ContentRules.definition_problems(_all(), catalogue, _register() + row % ["level.gone", "live"]),
		"there is no definition")
	_caught(ContentRules.definition_problems(_all(), catalogue, _register() + row % ["level.gone", "reserved"]),
		"not in the catalogue")
	var retired := catalogue.duplicate() as GameCatalogue
	retired.reserved_ids = PackedStringArray(["level.gone"])
	_caught(ContentRules.definition_problems(_all(), retired, _register()), "not in the register")
	equal(ContentRules.definition_problems(_all(), retired, _register() + row % ["level.gone", "reserved"]),
		PackedStringArray(), "agreeing is clean")


func test_bad_definitions_are_caught() -> void:
	var catalogue := load(GAME) as GameCatalogue
	var pickup := PickupDefinition.new()
	pickup.id = "pickup.test.empty"
	pickup.energy_delta = 0.0
	var all := _all()
	all.append(pickup)
	var found := ContentRules.definition_problems(all, catalogue, _register())
	_caught(found, "must be more than zero")
	_caught(found, "not reachable")
	var level := catalogue.levels[0].duplicate() as LevelDefinition
	level.name_key = "My Level"
	level.raft = level.raft.duplicate()
	var changed := catalogue.duplicate() as GameCatalogue
	var levels: Array[LevelDefinition] = [level]
	changed.levels = levels
	found = ContentRules.definition_problems([level] as Array[ContentDefinition], changed, _register())
	_caught(found, "must be a text key")
	_caught(found, "raft is not in the catalogue")


func test_bad_references_are_caught() -> void:
	var line := "[ext_resource type=\"Script\" path=\"%s\" id=\"3\"]\n"
	var there := func(path: String) -> bool: return not path.contains("gone")
	_caught(ContentRules.reference_problems({"scenes/a.tscn": line % "res://src/gone.gd"}, there), "is missing")
	_caught(ContentRules.reference_problems({"data/a.tres": line % "res://tests/x.tres"}, there), "may not use")
	var anchor := line % ContentRules.ANCHOR
	_caught(ContentRules.reference_problems({"scenes/play.tscn": anchor}, there), "has 0")
	_caught(ContentRules.reference_problems({"scenes/play.tscn":
		anchor + "script = ExtResource(\"3\")\nscript = ExtResource(\"3\")\n"}, there), "has 2")


func test_unlicensed_and_badly_imported_assets_are_caught() -> void:
	_caught(ContentRules.licence_problems(PackedStringArray(["art/ui/new.png"]), "| `icon.svg` |"), "add a row")
	var good := "compress/mode=2\nmipmaps/generate=true\n"
	equal(ContentRules.image_problems("art/gameplay/a.png", good, 1024), PackedStringArray(), "fine")
	_caught(ContentRules.image_problems("art/gameplay/a.png", good, 2048), "the most")
	_caught(ContentRules.image_problems("art/gameplay/a.png", "compress/mode=0\n", 64), "VRAM")
	_caught(ContentRules.image_problems("art/ui/a.png", good, 64), "mipmaps/generate=false")
	_caught(ContentRules.image_problems("art/misc/a.png", good, 64), "not a known")


func test_a_tuning_out_of_range_stops_the_level_with_a_message() -> void:
	var level := (load(GAME) as GameCatalogue).levels[0].duplicate() as LevelDefinition
	level.tuning = level.tuning.duplicate()
	level.tuning.energy_start = level.tuning.energy_max + 1.0
	_caught(level.problems(), "energy_start")
