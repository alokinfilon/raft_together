extends RefCounted
## Content validator: ids and their register, definitions, references, what a release may
## reach, licences and image import settings. Every rule takes its input as a value, so a
## test can hand it something broken.

const REGISTER := "docs/asset-id-register.md"
const LICENCES := "docs/asset-licence-register.md"
const ASSET_KINDS := ["png", "jpg", "jpeg", "tga", "psd", "exr", "svg", "webp", "glb", "gltf",
	"fbx", "blend", "wav", "ogg", "mp3", "ttf", "otf", "mp4"]
const IMAGE_KINDS := ["png", "jpg", "jpeg", "tga", "webp"]
## The largest side, by folder under art/ (design document 23). Needs checking on a phone.
const SIZE_CAPS := {"environment": 2048, "gameplay": 1024, "characters": 1024, "vfx": 1024, "coin": 1024, "obsticle": 1024,
	"ui": 2048, "palettes": 256}
## Folders whose images are drawn flat on screen, so they carry no mipmaps.
const WITHOUT_MIPMAPS := ["ui", "palettes"]
## An image allowed to differ: path to the reason, reviewed like code.
const ALLOWED_IMAGES := {}
const DEFAULT_TUNING := "res://data/tuning/tuning_default.tres"
const PLAY_SCENE := "scenes/play.tscn"
const ANCHOR := "res://src/gameplay/level/play_scene_anchor.gd"
const NAME_KEY := "^[a-z]+(\\.[a-z0-9_]+)+$"


## Every definition file under the folder, so a copied file cannot hide by not being listed.
static func definitions(folder: String) -> Array[ContentDefinition]:
	var found: Array[ContentDefinition] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			var loaded := load(folder.path_join(file)) as ContentDefinition
			if loaded != null:
				found.append(loaded)
	for child in DirAccess.get_directories_at(folder):
		found.append_array(definitions(folder.path_join(child)))
	return found


static func definition_problems(all: Array[ContentDefinition], catalogue: GameCatalogue,
		register: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if all.is_empty():
		problems.append("no definitions were checked")
	var reachable := {}
	for listed: ContentDefinition in catalogue.levels + catalogue.rafts + catalogue.hazards + catalogue.pickups:
		reachable[listed] = true
	for level in catalogue.levels:
		if level != null:
			reachable[level.tuning] = true
			if level.raft != null and not level.raft in catalogue.rafts:
				problems.append("%s: its raft is not in the catalogue" % level.id)
	# new levels start from this one, so it stays even while every level has a testing profile
	reachable[load(DEFAULT_TUNING)] = true
	var rows := register_rows(register)
	var seen := {}
	for one in all:
		var at := "%s (%s)" % [one.id, one.resource_path.get_file()]
		for problem in one.problems():
			problems.append("%s: %s" % [at, problem])
		if seen.has(one.id):
			problems.append("%s: the id is also used by %s; give the copy a new id" % [at, seen[one.id]])
		seen[one.id] = one.resource_path.get_file()
		if one.id in catalogue.reserved_ids:
			problems.append("%s: the id is retired and may not be used again" % at)
		elif rows.get(one.id) != "live":
			problems.append("%s: add it to %s as live" % [at, REGISTER])
		if not reachable.has(one):
			problems.append("%s: not reachable from the catalogue" % at)
		if one is LevelDefinition and RegEx.create_from_string(NAME_KEY).search((one as LevelDefinition).name_key) == null:
			problems.append("%s: name_key must be a text key" % at)
	# the catalogue's retired list is what is enforced; the register mirrors it
	for id: String in rows:
		if rows[id] == "live" and not seen.has(id):
			problems.append("%s: live in the register but there is no definition; retire it" % id)
		if rows[id] == "reserved" and not id in catalogue.reserved_ids:
			problems.append("%s: retired in the register but not in the catalogue" % id)
	for id in catalogue.reserved_ids:
		if rows.get(id) != "reserved":
			problems.append("%s: retired in the catalogue but not in the register" % id)
	return problems


## What the level list needs from every level of the game.
static func menu_problems(catalogue: GameCatalogue) -> PackedStringArray:
	var problems := PackedStringArray()
	for level in catalogue.levels:
		if level != null and level.thumbnail == null:
			problems.append("%s: needs a picture for the level list" % level.id)
	return problems


## {id: status} from the register's table.
static func register_rows(register: String) -> Dictionary:
	var rows := {}
	for line in register.split("\n"):
		var cells := line.strip_edges().split("|")
		if cells.size() >= 6 and cells[4].strip_edges() in ["live", "reserved"]:
			rows[cells[1].strip_edges()] = cells[4].strip_edges()
	return rows


## files is {path: text}. exists says whether a res:// path is there.
static func reference_problems(files: Dictionary, exists: Callable) -> PackedStringArray:
	var problems := PackedStringArray()
	var pattern := RegEx.create_from_string("\\[ext_resource[^\\]]*path=\"(res://[^\"]+)\"")
	for path: String in files:
		if not (path.ends_with(".tscn") or path.ends_with(".tres")):
			continue
		for found in pattern.search_all(files[path]):
			if not exists.call(found.get_string(1)):
				problems.append("%s: %s is missing" % [path, found.get_string(1)])
		# tests and tools are not packed, so a game file pointing there breaks the build
		if not path.begins_with("tests/") and not path.begins_with("tools/"):
			for found in pattern.search_all(files[path]):
				if found.get_string(1).begins_with("res://tests/") or found.get_string(1).begins_with("res://tools/"):
					problems.append("%s: a game file may not use %s" % [path, found.get_string(1)])
	if files.has(PLAY_SCENE):
		var text: String = files[PLAY_SCENE]
		var id := RegEx.create_from_string("path=\"%s\" id=\"([^\"]+)\"" % ANCHOR).search(text)
		var count := 0 if id == null else text.count("script = ExtResource(\"%s\")" % id.get_string(1))
		if count != 1:
			problems.append("%s: needs exactly one play anchor, has %d" % [PLAY_SCENE, count])
	return problems


## Every asset file needs a row naming it.
static func licence_problems(assets: PackedStringArray, register: String) -> PackedStringArray:
	var problems := PackedStringArray()
	for path in assets:
		if not register.contains("`%s`" % path):
			problems.append("%s: add a row to %s" % [path, LICENCES])
	return problems


## import_text is the asset's .import file; side its largest dimension.
static func image_problems(path: String, import_text: String, side: int) -> PackedStringArray:
	var problems := PackedStringArray()
	if not path.begins_with("art/") or ALLOWED_IMAGES.has(path):
		return problems
	var folder := path.get_slice("/", 1)
	if not SIZE_CAPS.has(folder):
		return PackedStringArray(["%s: art/%s is not a known image folder" % [path, folder]])
	if side > SIZE_CAPS[folder]:
		problems.append("%s: %d px, the most for art/%s is %d" % [path, side, folder, SIZE_CAPS[folder]])
	if not import_text.contains("compress/mode=2"):
		problems.append("%s: import as VRAM compressed" % path)
	var wants := "mipmaps/generate=%s" % ("false" if folder in WITHOUT_MIPMAPS else "true")
	if not import_text.contains(wants):
		problems.append("%s: set %s" % [path, wants])
	return problems


## Paths of asset files, relative to the project.
static func assets(folder: String = "res://") -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() in ASSET_KINDS:
			found.append(folder.path_join(file).trim_prefix("res://"))
	for child in DirAccess.get_directories_at(folder):
		var path := folder.path_join(child)
		# ignored folders and other projects are not part of the game
		if child.begins_with(".") or child == "builds" or FileAccess.file_exists(path.path_join(".gdignore")) \
				or FileAccess.file_exists(path.path_join("project.godot")):
			continue
		found.append_array(assets(path))
	return found
