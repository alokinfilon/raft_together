extends RefCounted
## Places a village river along a level's waypoints (docs/level-scenery-plan.md, prototype).
## plan() decides where everything goes and bake() turns that into nodes. The same level and
## seed always give the same plan. Looks only: no collision, no scripts.

const ART := "res://art/environment/"
const BAKED := "res://art/environment/baked/"
const SHADER := "res://art/environment/scenery.gdshader"
const PAINT := BAKED + "paint.tres"
## Half the water's width: the channel the level builder makes is 20 m.
const HALF_WIDTH := 9.0
## The bank walls are 2 m thick with their tops here; the shore band stands on them.
const SHORE_HEIGHT := 1.2
const LAND_HEIGHT := 1.15
const LAND_REACH := 40.0
const LAND_CELL := 2.0
const CHUNK := 60.0
## Metres from the water's edge to the fence and to the middle of the dirt path.
const FENCE_AT := 3.2
const PATH_AT := 5.0
const PATH_WIDTH := 1.7
const DIRT := Color(0.66, 0.48, 0.25)
## A fence panel's length, and how often a panel is left out for a way through.
const FENCE_PANEL := 5.9
## Strips that grow tufts and flowers: from and to (metres from the water), and metres of
## bank to each clump. The lip of the bank, then the meadow behind the path.
const GREENERY := [[1.7, 2.9, 1.4], [3.5, 4.0, 3.0], [6.2, 11.0, 1.1], [11.0, 20.0, 1.8]]
const FENCE_GAP_EVERY := 7
const GRASS := Color(0.26, 0.5, 0.1)
## The bank from under the water to the land: metres from the water's edge, height, colour.
const SHORE := [
	[-0.9, -0.45, Color(0.2, 0.17, 0.1)],
	[-0.15, 0.02, Color(0.36, 0.25, 0.13)],
	[0.0, 0.07, Color(0.86, 0.94, 0.97)],
	[0.3, 0.2, Color(0.4, 0.27, 0.13)],
	[0.9, 0.82, Color(0.58, 0.38, 0.18)],
	[1.4, 1.16, Color(0.66, 0.46, 0.22)],
	[1.8, 1.3, Color(0.42, 0.66, 0.14)],
	[3.0, 1.24, Color(0.33, 0.58, 0.11)],
	[5.5, 1.14, GRASS],
]
const SEEN_FROM := 100.0
const SMALL_SEEN_FROM := 70.0
# The share of a model's triangles the phone can afford; models already this light keep theirs.
const TREE_SHARE := 0.25
const SHARE := 0.35
const LIGHT_ENOUGH := 200
## How much stronger and further apart the models' flat colours are made. 1 leaves them.
const SATURATION := 1.45
const CONTRAST := 1.2
## Nothing this close to a checkpoint or finish gate, along the course.
const GATE_CLEAR := 3.0
## One wooden footbridge on a straight stretch. Its deck passes well over the camera.
const BRIDGE_DECK := 8.5
const BRIDGE_WIDTH := 3.0
## Metres from the water's middle to the posts, and to where the ramps reach the land.
const BRIDGE_POSTS := 11.0
const BRIDGE_FOOT := 22.0
## Metres along the course to the first bridge.
const BRIDGE_FIRST := 170.0
const BRIDGE_GATE_CLEAR := 12.0
## Metres of course between one bridge and the next.
const BRIDGE_EVERY := 300.0

## base is the radius of trunk or wall that nothing else may stand in; crowns may overlap.
const MODELS := {
	"house_1": {"file": "buildings/fbx/House_1.fbx", "base": 1.45, "scale": [1.5, 1.7]},
	"house_2": {"file": "buildings/fbx/House_2.fbx", "base": 1.55, "scale": [1.5, 1.7]},
	"inn": {"file": "buildings/fbx/Inn.fbx", "base": 2.1, "scale": [1.45, 1.55]},
	"blacksmith": {"file": "buildings/fbx/Blacksmith.fbx", "base": 1.9, "scale": [1.45, 1.6]},
	"stable": {"file": "buildings/fbx/Stable.fbx", "base": 2.4, "scale": [1.6, 1.6]},
	"mill": {"file": "buildings/fbx/Mill.fbx", "base": 2.2, "scale": [1.9, 1.9]},
	"well": {"file": "buildings/fbx/Well.fbx", "base": 1.0, "scale": [1.3, 1.3]},
	"stall": {"file": "buildings/fbx/MarketStand_1.fbx", "base": 0.7, "scale": [1.8, 1.8]},
	"cottage_a": {"file": "buildings/gltf/Houses_SecondAge_1_Level1.gltf", "base": 0.5, "scale": [5.0, 5.4]},
	"cottage_b": {"file": "buildings/gltf/Houses_SecondAge_1_Level2.gltf", "base": 0.6, "scale": [4.4, 4.8]},
	"cottage_c": {"file": "buildings/gltf/Houses_SecondAge_1_Level3.gltf", "base": 0.55, "scale": [4.4, 4.8]},
	"cottage_d": {"file": "buildings/gltf/Houses_SecondAge_2_Level1.gltf", "base": 0.48, "scale": [4.8, 5.2]},
	"cottage_e": {"file": "buildings/gltf/Houses_SecondAge_2_Level2.gltf", "base": 0.75, "scale": [4.4, 4.8]},
	"cottage_f": {"file": "buildings/gltf/Houses_SecondAge_2_Level3.gltf", "base": 0.95, "scale": [4.0, 4.4]},
	"cottage_g": {"file": "buildings/gltf/Houses_SecondAge_3_Level3.gltf", "base": 0.72, "scale": [4.4, 4.8]},
	"windmill": {"file": "buildings/gltf/Windmill_SecondAge.gltf", "base": 0.7, "scale": [7.0, 7.0]},
	"market": {"file": "buildings/gltf/Market_SecondAge_Level1.gltf", "base": 0.95, "scale": [3.6, 3.6]},
	"tree_1": {"file": "trees/fbx/CommonTree_1.fbx", "base": 0.7, "scale": [1.5, 2.3]},
	"tree_3": {"file": "trees/fbx/CommonTree_3.fbx", "base": 0.7, "scale": [1.4, 2.0]},
	"tree_4": {"file": "trees/fbx/CommonTree_4.fbx", "base": 0.7, "scale": [1.5, 2.2]},
	"tree_5": {"file": "trees/fbx/CommonTree_5.fbx", "base": 0.7, "scale": [1.5, 2.2]},
	"birch_1": {"file": "trees/fbx/BirchTree_1.fbx", "base": 0.6, "scale": [1.2, 1.8]},
	"birch_3": {"file": "trees/fbx/BirchTree_3.fbx", "base": 0.6, "scale": [1.1, 1.6]},
	"pine_1": {"file": "trees/fbx/PineTree_1.fbx", "base": 0.7, "scale": [1.6, 2.4]},
	"pine_3": {"file": "trees/fbx/PineTree_3.fbx", "base": 0.7, "scale": [1.4, 2.1]},
	"willow_1": {"file": "trees/fbx/Willow_1.fbx", "base": 0.7, "scale": [1.5, 2.0]},
	"willow_3": {"file": "trees/fbx/Willow_3.fbx", "base": 0.7, "scale": [1.6, 2.2]},
	"autumn_tree": {"file": "trees/fbx/CommonTree_Autumn_1.fbx", "base": 0.7, "scale": [1.5, 2.1]},
	"autumn_birch": {"file": "trees/fbx/BirchTree_Autumn_1.fbx", "base": 0.6, "scale": [1.2, 1.7]},
	"bush_1": {"file": "other/fbx/Bush_1.fbx", "base": 0.6, "scale": [0.8, 1.4]},
	"bush_2": {"file": "other/fbx/Bush_2.fbx", "base": 0.6, "scale": [0.8, 1.4]},
	"grass": {"file": "other/fbx/Grass.fbx", "base": 0.2, "scale": [0.6, 1.0]},
	"flowers": {"file": "other/fbx/Flowers.fbx", "base": 0.3, "scale": [0.8, 1.2]},
	"rock_1": {"file": "other/fbx/Rock_Moss_1.fbx", "base": 0.4, "scale": [0.6, 1.1]},
	"rock_2": {"file": "other/fbx/Rock_Moss_2.fbx", "base": 0.4, "scale": [0.6, 1.1]},
	"barn": {"file": "buildings/fbx/SmallBarn.fbx", "base": 3.0, "scale": [1.3, 1.3]},
	"silo": {"file": "buildings/fbx/Silo.fbx", "base": 1.8, "scale": [1.1, 1.1]},
	"gazebo": {"file": "buildings/fbx/Gazebo.fbx", "base": 0.65, "scale": [3.0, 3.0]},
	"wheat": {"file": "buildings/gltf/Farm_SecondAge_Level1_Wheat.gltf", "base": 0.65, "scale": [6.0, 6.0]},
	"fence": {"file": "other/fbx/Fence.fbx", "base": 1.0, "scale": [1.0, 1.0]},
	"bench": {"file": "other/fbx/Bench_1.fbx", "base": 0.35, "scale": [2.5, 2.5]},
	"cart": {"file": "other/fbx/Cart.fbx", "base": 0.5, "scale": [2.2, 2.2]},
	"barrel": {"file": "other/fbx/Barrel.fbx", "base": 0.1, "scale": [5.0, 5.5]},
	"crate": {"file": "other/fbx/Crate.fbx", "base": 0.1, "scale": [5.0, 6.0]},
	"hay": {"file": "other/fbx/Hay.fbx", "base": 0.1, "scale": [7.0, 8.0]},
	"bags": {"file": "other/fbx/Bags.fbx", "base": 0.15, "scale": [4.0, 4.5]},
	# made here rather than modelled
	"tuft": {"file": "other/made/tuft", "made": true, "base": 0.2, "scale": [0.8, 1.5]},
	"blooms_white": {"file": "other/made/blooms_white", "made": true, "base": 0.4, "scale": [0.8, 1.3]},
	"blooms_yellow": {"file": "other/made/blooms_yellow", "made": true, "base": 0.4, "scale": [0.8, 1.3]},
	"blooms_pink": {"file": "other/made/blooms_pink", "made": true, "base": 0.4, "scale": [0.8, 1.3]},
	"reeds": {"file": "other/made/reeds", "made": true, "base": 0.3, "scale": [0.8, 1.3]},
	"lily": {"file": "other/made/lily", "made": true, "base": 0.5, "scale": [0.8, 1.4]},
	"lily_flower": {"file": "other/made/lily_flower", "made": true, "base": 0.5, "scale": [0.9, 1.3]},
}
## The pieces: each is one bank for PIECE_LENGTH metres, arranged by hand.
## An entry is [what, metres along from the middle, metres from the water]. "house" takes the
## next house kind, "tree" a tree, "tall" the windmill or the mill. Biggest things come first,
## so a smaller one that would overlap is the one left out.
const PIECE_LENGTH := 40.0
const PIECES := {
	"street": [["house", -13, 8], ["house", 1, 12], ["house", 14, 8],
		["tree", -6, 15], ["tree", 8, 16], ["tree", 19, 13], ["bench", 1, 4],
		["flowers", -9, 5], ["flowers", -3, 8], ["flowers", 6, 6], ["flowers", 10, 4],
		["bush_1", -18, 7], ["bush_2", 7, 11]],
	"market": [["inn", -11, 12], ["house", 14, 12], ["market", -1, 7], ["stall", 8, 6], ["well", 4, 14],
		["tree", -19, 9], ["tree", 7, 18],
		["barrel", -5, 6], ["barrel", -4, 7], ["crate", 12, 5], ["cart", -8, 4], ["bench", 3, 3.5],
		["flowers", -15, 5], ["flowers", 18, 6]],
	"farm": [["barn", -11, 12], ["silo", 0, 15], ["wheat", 10, 9], ["house", 18, 16],
		["tree", -19, 17], ["tree", 6, 17],
		["hay", -5, 7], ["hay", -3, 8], ["cart", 0, 7], ["bags", -4, 6], ["flowers", 16, 6]],
	"mill": [["tall", 0, 10], ["house", -14, 14], ["house", 15, 13],
		["tree", -18, 7], ["tree", 9, 17], ["crate", 5, 6], ["crate", 6, 7], ["bags", -5, 7], ["barrel", -6, 6],
		["flowers", -10, 5], ["flowers", 11, 6], ["bush_1", -8, 13]],
	"orchard": [["tree", -15, 6], ["tree", -5, 6], ["tree", 5, 6], ["tree", 15, 6],
		["tree", -10, 12], ["tree", 0, 12], ["tree", 10, 12], ["tree", -15, 18], ["tree", 5, 18], ["crate", 0, 5], ["flowers", -8, 8], ["flowers", 12, 9]],
	"park": [["gazebo", 0, 10], ["willow_3", -13, 7], ["willow_1", 13, 8], ["tree", -7, 17], ["tree", 8, 17],
		["bench", -5, 4], ["bench", 6, 4], ["flowers", -3, 7], ["flowers", 3, 7], ["flowers", 0, 5],
		["flowers", -17, 5], ["bush_1", 18, 6], ["bush_2", -10, 12]],
	"woods": [["tree", -16, 7], ["tree", -7, 12], ["tree", 3, 7], ["tree", 13, 11],
		["tree", -14, 17], ["tree", -1, 18], ["tree", 10, 18], ["tree", 18, 6],
		["bush_1", -10, 5], ["bush_2", 8, 5], ["bush_1", 1, 13]],
	"meadow": [["house", 6, 14], ["tree", -14, 12], ["tree", -9, 17], ["tree", 16, 9], ["flowers", -12, 5], ["flowers", -5, 8], ["flowers", -2, 4], ["flowers", 3, 5],
		["flowers", 12, 5], ["bush_2", -17, 6]],
}
## The two banks of each stretch, in order, then again with the banks swapped. Each pair is
## about equally full, so neither side looks bare.
const PAIRS := [["street", "market"], ["orchard", "farm"], ["mill", "street"], ["park", "meadow"],
	["market", "street"], ["farm", "orchard"], ["street", "mill"], ["woods", "park"]]
## Every kind of house, taken in turn, so neighbours differ.
const HOUSES := ["house_1", "cottage_a", "house_2", "cottage_e", "cottage_c", "cottage_g",
	"blacksmith", "cottage_b", "cottage_f", "cottage_d"]
const TREES := {"tree_1": 2, "tree_3": 2, "tree_4": 3, "tree_5": 3, "birch_1": 2, "birch_3": 2,
	"pine_1": 1, "pine_3": 1, "autumn_tree": 1, "autumn_birch": 1}
## The unbroken line of trees behind the pieces, the same on both banks.
const BACKDROP := [22.0, 30.0]
const BACKDROP_STEP := 8.0
## Stones and plants scattered at random: distance from the water, grid spacing, share filled.
const GROUND := [
	{"from": 0.3, "to": 1.7, "spacing": 2.6, "fill": 0.55,
		"models": {"rock_1": 2, "rock_2": 2, "grass": 5, "flowers": 1}},
	{"from": 2.0, "to": 20.0, "spacing": 5.0, "fill": 0.3,
		"models": {"grass": 6, "rock_1": 1, "rock_2": 1, "bush_1": 1}},
]
## These repeat often and are drawn as many copies; everything else is merged by stretch.
const SCATTERED := ["trees/", "other/fbx/Bush", "other/fbx/Grass", "other/fbx/Flowers", "other/fbx/Rock", "other/made/"]


## [{model, at: Vector3, yaw, scale}] for a level.
static func plan(level: LevelRoot, level_seed: int) -> Array[Dictionary]:
	var line := _line(level)
	var gates := _gates(level)
	var taken := {}
	var placed: Array[Dictionary] = []
	for bridge in bridges(line, gates):
		var across := Vector2(bridge.x.y, -bridge.x.x)
		for side: float in [-1.0, 1.0]:
			for reach: float in [11.0, 14.0, 17.0, 20.0]:
				_take(taken, bridge.origin + across * side * reach, 2.2)
	var length := 0.0
	for index in line.size() - 1:
		length += line[index].distance_to(line[index + 1])
	_fences(line, gates, length, taken, placed)
	_margins(line, gates, length, level_seed, placed)
	_pieces(line, gates, length, level_seed, taken, placed)
	_backdrop(line, gates, length, level_seed, taken, placed)
	var low := line[0]
	var high := line[0]
	for point in line:
		low = low.min(point)
		high = high.max(point)
	var rng := RandomNumberGenerator.new()
	for band_index in GROUND.size():
		var band: Dictionary = GROUND[band_index]
		var spacing: float = band.spacing
		var reach: float = HALF_WIDTH + band.to
		for ix in range(floori((low.x - reach) / spacing), ceili((high.x + reach) / spacing)):
			for iz in range(floori((low.y - reach) / spacing), ceili((high.y + reach) / spacing)):
				# one cell's numbers depend on nothing else, so a change stays local
				rng.seed = hash([level_seed, band_index, ix, iz])
				if rng.randf() > band.fill:
					continue
				var at := Vector2(ix + 0.5 + rng.randf_range(-0.4, 0.4), iz + 0.5 + rng.randf_range(-0.4, 0.4)) * spacing
				var d := edge_distance(line, at)
				if d < band.from or d > band.to:
					continue
				var id := _pick(band.models, rng)
				var size: float = rng.randf_range(MODELS[id].scale[0], MODELS[id].scale[1])
				_put(line, gates, taken, placed, id, at, rng.randf_range(0.0, TAU), size)
	_greenery(line, gates, length, level_seed, taken, placed)
	return placed


## Grass tufts everywhere green, with patches of one colour of flower among them. They are
## added last and take no room, so they only fill what the rest left.
static func _greenery(line: PackedVector2Array, gates: Array[Transform2D], length: float,
		level_seed: int, taken: Dictionary, placed: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	for side in 2:
		var bank := 1.0 if side == 0 else -1.0
		for strip in GREENERY.size():
			var every: float = GREENERY[strip][2]
			for step in floori(length / every):
				rng.seed = hash([level_seed, "green", side, strip, step])
				var spot := _along(line, (step + rng.randf()) * every)
				var out := Vector2(-spot[1].y, spot[1].x) * bank
				var at: Vector2 = spot[0] + out * (HALF_WIDTH + rng.randf_range(GREENERY[strip][0], GREENERY[strip][1]))
				var d := edge_distance(line, at)
				if d < 1.5 or absf(d - PATH_AT) < PATH_WIDTH / 2.0 + 0.2 or _at_gate(gates, at, d) \
						or _blocked(taken, at, 0.1):
					continue
				var id := "tuft"
				# a patch of flowers runs for some metres, then plain grass again
				if rng.randf() < 0.45 and sin(step * every * 0.23 + strip * 2.0 + side) > 0.35:
					id = ["blooms_white", "blooms_yellow", "blooms_pink"][absi(floori(step * every / 27.0) + side) % 3]
				placed.append(_item(id, at, d, rng.randf_range(0.0, TAU),
					rng.randf_range(MODELS[id].scale[0], MODELS[id].scale[1])))


## Metres from the water's edge to a point on the ground; negative is in the water.
static func edge_distance(line: PackedVector2Array, at: Vector2) -> float:
	var best := INF
	for index in line.size() - 1:
		var from := line[index]
		var along := line[index + 1] - from
		var t := (at - from).dot(along) / along.length_squared()
		var distance := at.distance_to(from + along * clampf(t, 0.0, 1.0)) - HALF_WIDTH
		# past either end of the course the water stops at the end wall
		var past := 0.0
		if index == 0 and t < 0.0:
			past = -t * along.length()
		elif index == line.size() - 2 and t > 1.0:
			past = (t - 1.0) * along.length()
		if past > 0.0:
			distance = maxf(distance, past - 1.0)
		best = minf(best, distance)
	return best


## The nodes for a plan: the land, then for each stretch one merged mesh of its buildings and
## one MultiMesh for each other model.
static func bake(level: LevelRoot, placed: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "Scenery"
	_land(root, _line(level))
	_shore(root, _line(level))
	_paths(root, _line(level), placed)
	var paint := _paint()
	for bridge in bridges(_line(level), _gates(level)):
		_bridge(root, bridge, paint)
	var sources := {}
	var groups := {}
	var blocks := {}
	for item in placed:
		var id: String = item.model
		if not sources.has(id):
			sources[id] = _source(id, paint)
		var stretch := floori((item.at as Vector3).z / CHUNK)
		var file: String = MODELS[id].file
		var built := not SCATTERED.any(func(start: String) -> bool: return file.begins_with(start))
		var into := blocks if built else groups
		var key: Variant = stretch if built else "%s_%d" % [id, stretch]
		if not into.has(key):
			into[key] = []
		(into[key] as Array).append(item)
	for stretch: int in blocks:
		var items: Array = blocks[stretch]
		var middle := _middle(items)
		var tool := SurfaceTool.new()
		for item: Dictionary in items:
			var source: Dictionary = sources[item.model]
			tool.append_from(source.mesh, 0, _stand(item, middle) * (source.within as Transform3D))
		var mesh := tool.commit()
		mesh.surface_set_material(0, paint)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		_add(root, node, "Built_%d" % stretch, middle)
	for key: String in groups:
		var items: Array = groups[key]
		var id: String = items[0].model
		var source: Dictionary = sources[id]
		var middle := _middle(items)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _saved(id, source.mesh)
		many.instance_count = items.size()
		for index in items.size():
			many.set_instance_transform(index, _stand(items[index], middle) * (source.within as Transform3D))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		_add(root, node, key, middle)
		if id == "tuft" or id.begins_with("blooms"):
			node.visibility_range_end = SMALL_SEEN_FROM
	return root


static func _add(root: Node3D, node: GeometryInstance3D, title: String, at: Vector3) -> void:
	node.name = title
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = SEEN_FROM
	root.add_child(node)
	node.owner = root


static func _middle(items: Array) -> Vector3:
	var middle := Vector3.ZERO
	for item: Dictionary in items:
		middle += item.at
	return middle / items.size()


static func _stand(item: Dictionary, middle: Vector3) -> Transform3D:
	var basis := Basis(Vector3.UP, item.yaw).scaled(Vector3.ONE * float(item.scale))
	return Transform3D(basis, (item.at as Vector3) - middle)


## Richer, with darks darker and lights a little brighter.
static func _vivid(colour: Color) -> Color:
	var value := clampf((colour.v - 0.4) * CONTRAST + 0.48, 0.14, 0.82)
	return Color.from_hsv(colour.h, minf(colour.s * SATURATION, 1.0), value)


## One material for everything painted by its corners, saved so all the scenery shares it.
static func _paint() -> ShaderMaterial:
	if ResourceLoader.exists(PAINT):
		return load(PAINT) as ShaderMaterial
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADER) as Shader
	DirAccess.make_dir_recursive_absolute(BAKED)
	ResourceSaver.save(paint, PAINT)
	paint.take_over_path(PAINT)
	return paint


## Kept on its own, so the scenery file stays small and levels can share it.
static func _saved(id: String, mesh: ArrayMesh) -> ArrayMesh:
	DirAccess.make_dir_recursive_absolute(BAKED)
	var path := BAKED + id + ".res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	return mesh


## The model's parts as one mesh, and where that sits inside the model.
static func _source(id: String, paint: Material) -> Dictionary:
	if MODELS[id].has("made"):
		return {"mesh": _made(id, paint), "within": Transform3D.IDENTITY}
	var scene := load(ART + str(MODELS[id].file)) as PackedScene
	var model := scene.instantiate() as Node3D
	var shown: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		shown.append(model)
	# every part in one surface, coloured per corner: one draw call however many materials
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var order := PackedInt32Array()
	for found: MeshInstance3D in shown:
		var within := Transform3D.IDENTITY
		var node: Node = found
		while node is Node3D:
			within = (node as Node3D).transform * within
			node = node.get_parent()
		var turned := within.basis.inverse().transposed()
		var soft: bool = str(MODELS[id].file).begins_with("trees/") or str(MODELS[id].file).begins_with("other/")
		for surface in found.mesh.get_surface_count():
			var from := found.get_active_material(surface) as BaseMaterial3D
			if from != null and from.albedo_texture != null:
				push_warning(id + ": a texture is lost; only flat colours are kept")
			var colour := _vivid(from.albedo_color) if from != null else Color.WHITE
			var part: Array = found.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = part[Mesh.ARRAY_VERTEX]
			var start := corners.size()
			for point in points:
				corners.append(within * point)
				colours.append(colour)
			for normal: Vector3 in _smoothed(part, 80.0 if soft else 40.0):
				normals.append((turned * normal).normalized())
			if part[Mesh.ARRAY_INDEX] == null:
				for index in points.size():
					order.append(start + index)
			else:
				for index: int in part[Mesh.ARRAY_INDEX]:
					order.append(start + index)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = order
	var share := TREE_SHARE if str(MODELS[id].file).begins_with("trees/") else SHARE
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _lighter(arrays, share))
	mesh.surface_set_material(0, paint)
	model.free()
	return {"mesh": mesh, "within": Transform3D.IDENTITY}


## The same shape from fewer triangles: the engine's own simplification, taking the first
## level that is down to the share asked for, and dropping the corners it no longer uses.
static func _lighter(arrays: Array, share: float) -> Array:
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if order.size() <= LIGHT_ENOUGH * 3:
		return arrays
	var simplifier := ImporterMesh.new()
	simplifier.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	simplifier.generate_lods(80.0, 60.0, [])
	var chosen := order
	for level in simplifier.get_surface_lod_count(0):
		chosen = simplifier.get_surface_lod_indices(0, level)
		if chosen.size() <= order.size() * share * 1.15:
			break
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var new_corners := PackedVector3Array()
	var new_normals := PackedVector3Array()
	var new_colours := PackedColorArray()
	var new_order := PackedInt32Array()
	var moved := {}
	for index in chosen:
		if not moved.has(index):
			moved[index] = new_corners.size()
			new_corners.append(corners[index])
			new_normals.append(normals[index])
			new_colours.append(colours[index])
		new_order.append(moved[index])
	var result: Array = []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = new_corners
	result[Mesh.ARRAY_NORMAL] = new_normals
	result[Mesh.ARRAY_COLOR] = new_colours
	result[Mesh.ARRAY_INDEX] = new_order
	return result


## The models are faceted. Each corner takes the average of the faces around its point that
## turn less than this many degrees from its own, so curves shade softly and edges stay.
static func _smoothed(part: Array, degrees: float) -> PackedVector3Array:
	var points: PackedVector3Array = part[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = part[Mesh.ARRAY_NORMAL]
	var order := PackedInt32Array()
	if part[Mesh.ARRAY_INDEX] == null:
		order.resize(points.size())
		for index in points.size():
			order[index] = index
	else:
		order = part[Mesh.ARRAY_INDEX]
	var around := {}
	for first in range(0, order.size(), 3):
		var a := points[order[first]]
		# left unnormalised, so a larger face counts for more
		var face := (points[order[first + 2]] - a).cross(points[order[first + 1]] - a)
		if face.dot(normals[order[first]]) < 0.0:
			face = -face
		for corner in 3:
			var key := Vector3i((points[order[first + corner]] * 1000.0).round())
			if not around.has(key):
				around[key] = PackedVector3Array()
			var faces: PackedVector3Array = around[key]
			faces.append(face)
			around[key] = faces
	var least := cos(deg_to_rad(degrees))
	var result := PackedVector3Array()
	for index in points.size():
		var sum := Vector3.ZERO
		for face: Vector3 in around.get(Vector3i((points[index] * 1000.0).round()), PackedVector3Array()):
			if face.normalized().dot(normals[index]) >= least:
				sum += face
		result.append(sum.normalized() if sum.length_squared() > 0.0 else normals[index])
	return result


static func _bank_height(d: float) -> float:
	for index in range(1, SHORE.size()):
		if d <= float(SHORE[index][0]):
			var from: Array = SHORE[index - 1]
			var to: Array = SHORE[index]
			return lerpf(from[1], to[1], inverse_lerp(from[0], to[0], d))
	return LAND_HEIGHT


## The natural banks: a dirt slope with a lip of grass, its water's edge wandering a little.
static func _shore(root: Node3D, line: PackedVector2Array) -> void:
	var paint := _paint()
	var length := 0.0
	for index in line.size() - 1:
		length += line[index].distance_to(line[index + 1])
	var tools := {}
	var rows: Array = []
	for step in range(0, floori(length / 2.0) + 1):
		var spot := _along(line, step * 2.0)
		var row := {"stretch": floori(spot[0].y / CHUNK), "sides": []}
		for side: float in [1.0, -1.0]:
			var out := Vector2(-spot[1].y, spot[1].x) * side
			var along := step * 2.0
			var wobble := 0.3 * sin(along * 0.37 + side * 2.0) + 0.16 * sin(along * 0.91 + side)
			var points: Array = []
			for ring: Array in SHORE:
				var d: float = ring[0]
				# the wandering dies away before the shore meets the flat land
				var at: Vector2 = spot[0] + out * (HALF_WIDTH + d + wobble * clampf((5.5 - d) / 3.5, 0.0, 1.0))
				points.append(Vector3(at.x, ring[1], at.y))
			(row.sides as Array).append(points)
		rows.append(row)
	for index in rows.size() - 1:
		var key: int = rows[index].stretch
		if not tools.has(key):
			var fresh := SurfaceTool.new()
			fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = fresh
		var tool: SurfaceTool = tools[key]
		for side in 2:
			var near: Array = rows[index].sides[side]
			var far: Array = rows[index + 1].sides[side]
			for ring in SHORE.size() - 1:
				var corners := [[near[ring], ring], [far[ring], ring], [far[ring + 1], ring + 1],
					[near[ring], ring], [far[ring + 1], ring + 1], [near[ring + 1], ring + 1]]
				# the two banks are mirror images, so one of them is wound the other way
				if side == 0:
					corners.reverse()
				var a: Vector3 = corners[0][0]
				var normal := (corners[2][0] as Vector3 - a).cross(corners[1][0] as Vector3 - a).normalized()
				if normal.y < 0.0:
					normal = -normal
					corners.reverse()
				for corner: Array in corners:
					tool.set_color(SHORE[corner[1]][2])
					tool.set_normal(normal)
					tool.add_vertex(corner[0])
	for key: int in tools:
		var node := MeshInstance3D.new()
		var mesh := (tools[key] as SurfaceTool).commit()
		mesh.surface_set_material(0, paint)
		node.mesh = mesh
		node.name = "Shore_%d" % key
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		node.owner = root


## A dirt path along each bank, and a short one to every door.
static func _paths(root: Node3D, line: PackedVector2Array, placed: Array[Dictionary]) -> void:
	var length := 0.0
	for index in line.size() - 1:
		length += line[index].distance_to(line[index + 1])
	var strips := {}
	for side: float in [1.0, -1.0]:
		var before := PackedVector2Array()
		for step in floori(length / 2.0) + 1:
			var spot := _along(line, step * 2.0)
			var out := Vector2(-spot[1].y, spot[1].x) * side
			var wander := 0.35 * sin(step * 0.31 + side) + 0.15 * sin(step * 0.83)
			var middle := spot[0] + out * (HALF_WIDTH + PATH_AT + wander)
			var now := PackedVector2Array([middle - out * PATH_WIDTH / 2.0, middle + out * PATH_WIDTH / 2.0])
			if not before.is_empty():
				_quad(strips, before[0], before[1], now[1], now[0], 1.265)
			before = now
	for item in placed:
		if not item.model in HOUSES:
			continue
		var at := Vector2((item.at as Vector3).x, (item.at as Vector3).z)
		var door := Vector2(sin(float(item.yaw)), cos(float(item.yaw)))
		var reach := edge_distance(line, at) - PATH_AT
		if reach > 0.5:
			var across := door.orthogonal() * 0.55
			var end := at + door * reach
			_quad(strips, at - across, at + across, end + across, end - across, 1.255)
	var paint := _paint()
	for key: int in strips:
		var corners: PackedVector3Array = strips[key]
		var up := PackedVector3Array()
		up.resize(corners.size())
		up.fill(Vector3.UP)
		var colours := PackedColorArray()
		colours.resize(corners.size())
		colours.fill(DIRT)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = corners
		arrays[Mesh.ARRAY_NORMAL] = up
		arrays[Mesh.ARRAY_COLOR] = colours
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, paint)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.name = "Path_%d" % key
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		node.owner = root


## A flat four-cornered patch, facing up whichever way round the corners come.
static func _quad(strips: Dictionary, a: Vector2, b: Vector2, c: Vector2, d: Vector2, height: float) -> void:
	var key := floori(a.y / CHUNK)
	if not strips.has(key):
		strips[key] = PackedVector3Array()
	var corners: PackedVector3Array = strips[key]
	for triangle: Array in [[a, b, c], [a, c, d]]:
		# front faces run clockwise seen from above
		if ((triangle[1] as Vector2) - triangle[0]).cross((triangle[2] as Vector2) - triangle[0]) < 0.0:
			triangle.reverse()
		for point: Vector2 in triangle:
			corners.append(Vector3(point.x, height, point.y))
	strips[key] = corners


## Cattails and lily pads.
static func _made(id: String, paint: Material) -> ArrayMesh:
	var parts := {"points": PackedVector3Array(), "normals": PackedVector3Array(),
		"colours": PackedColorArray(), "order": PackedInt32Array()}
	if id == "tuft":
		for blade in 7:
			var turn := blade * 2.4
			var foot := Vector3(cos(turn), 0.0, sin(turn)) * (0.05 + 0.025 * blade)
			var tip := foot * 2.4 + Vector3(0.0, 0.3 + 0.07 * (blade % 3), 0.0)
			_blade(parts, foot, tip, 0.09, Color(0.42, 0.68, 0.12) if blade % 2 == 0 else Color(0.34, 0.6, 0.1))
	elif id.begins_with("blooms"):
		var petal := Color(0.98, 0.98, 0.94)
		if id == "blooms_yellow":
			petal = Color(1.0, 0.83, 0.12)
		elif id == "blooms_pink":
			petal = Color(1.0, 0.55, 0.72)
		for flower in 7:
			var turn := flower * 2.4
			var foot := Vector3(cos(turn), 0.0, sin(turn)) * (0.1 + 0.08 * flower)
			var head := foot + Vector3(0.0, 0.26 + 0.06 * (flower % 3), 0.0)
			_blade(parts, foot, head, 0.05, Color(0.34, 0.58, 0.1))
			_disc(parts, head, 0.11, petal, 0.0)
			_disc(parts, head + Vector3(0.0, 0.015, 0.0), 0.04, Color(0.95, 0.65, 0.05), 0.0)
	elif id == "reeds":
		var leaf := Color(0.3, 0.55, 0.12)
		for blade in 9:
			var turn := blade * 2.4
			var foot := Vector3(cos(turn), 0.0, sin(turn)) * (0.08 + 0.03 * blade)
			var tall := 0.8 + 0.09 * (blade % 4)
			var top := foot * 2.2 + Vector3(0.0, tall, 0.0)
			var lean := Basis(Quaternion(Vector3.UP, (top - foot).normalized()))
			_box(parts, (foot + top) / 2.0, Vector3(0.05, foot.distance_to(top), 0.05), leaf, lean)
			if blade % 3 == 0:
				_box(parts, top, Vector3(0.12, 0.34, 0.12), Color(0.38, 0.2, 0.08), lean)
	else:
		_disc(parts, Vector3.ZERO, 0.55, Color(0.24, 0.55, 0.16), 0.5)
		if id == "lily_flower":
			for petal in 6:
				var turn := petal * TAU / 6.0
				_disc(parts, Vector3(cos(turn) * 0.13, 0.06, sin(turn) * 0.13), 0.14, Color(1.0, 0.76, 0.86), 0.0)
			_disc(parts, Vector3(0.0, 0.1, 0.0), 0.09, Color(1.0, 0.82, 0.2), 0.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = parts.points
	arrays[Mesh.ARRAY_NORMAL] = parts.normals
	arrays[Mesh.ARRAY_COLOR] = parts.colours
	arrays[Mesh.ARRAY_INDEX] = parts.order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	return mesh


## A pointed leaf: one triangle, shown from both sides, lit as the ground is.
static func _blade(parts: Dictionary, foot: Vector3, tip: Vector3, width: float, colour: Color) -> void:
	var points: PackedVector3Array = parts.points
	var normals: PackedVector3Array = parts.normals
	var colours: PackedColorArray = parts.colours
	var order: PackedInt32Array = parts.order
	var start := points.size()
	var across := Vector3(tip.z - foot.z, 0.0, foot.x - tip.x).normalized() * width / 2.0
	if across == Vector3.ZERO:
		across = Vector3(width / 2.0, 0.0, 0.0)
	for point: Vector3 in [foot - across, foot + across, tip]:
		points.append(point)
		normals.append(Vector3.UP)
		colours.append(colour)
	order.append_array([start, start + 1, start + 2, start, start + 2, start + 1])
	parts.points = points
	parts.normals = normals
	parts.colours = colours
	parts.order = order


## A flat circle facing up, with a wedge of notch radians cut out.
static func _disc(parts: Dictionary, at: Vector3, radius: float, colour: Color, notch: float) -> void:
	var points: PackedVector3Array = parts.points
	var normals: PackedVector3Array = parts.normals
	var colours: PackedColorArray = parts.colours
	var order: PackedInt32Array = parts.order
	var middle := points.size()
	points.append(at)
	for index in 11:
		var turn := notch / 2.0 + index * (TAU - notch) / 10.0
		points.append(at + Vector3(cos(turn), 0.0, sin(turn)) * radius)
	for index in 12:
		normals.append(Vector3.UP)
		colours.append(colour)
	for index in 10:
		order.append_array([middle, middle + 1 + index, middle + 2 + index])
	parts.points = points
	parts.normals = normals
	parts.colours = colours
	parts.order = order


## Flat land beyond the bank walls, in cells, so a bend never overlaps the water.
static func _land(root: Node3D, line: PackedVector2Array) -> void:
	var low := line[0]
	var high := line[0]
	for point in line:
		low = low.min(point)
		high = high.max(point)
	var reach := Vector2.ONE * (HALF_WIDTH + LAND_REACH)
	var chunks := {}
	var x := floorf((low.x - reach.x) / LAND_CELL) * LAND_CELL
	while x < high.x + reach.x:
		var z := floorf((low.y - reach.y) / LAND_CELL) * LAND_CELL
		while z < high.y + reach.y:
			var d := edge_distance(line, Vector2(x + LAND_CELL / 2.0, z + LAND_CELL / 2.0))
			# the shore draws the first metres; flat cells there would bury its slope
			if d >= 3.4 and d <= LAND_REACH:
				var key := floori(z / CHUNK)
				if not chunks.has(key):
					chunks[key] = PackedVector3Array()
				var corners: PackedVector3Array = chunks[key]
				for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					corners.append(Vector3(x + corner.x * LAND_CELL, LAND_HEIGHT, z + corner.y * LAND_CELL))
				chunks[key] = corners
			z += LAND_CELL
		x += LAND_CELL
	var green := ShaderMaterial.new()
	green.shader = load(SHADER) as Shader
	green.set_shader_parameter("tint", GRASS)
	for key: int in chunks:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var corners: PackedVector3Array = chunks[key]
		var up := PackedVector3Array()
		up.resize(corners.size())
		up.fill(Vector3.UP)
		arrays[Mesh.ARRAY_VERTEX] = corners
		arrays[Mesh.ARRAY_NORMAL] = up
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, green)
		var node := MeshInstance3D.new()
		node.name = "Land_%d" % key
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		node.owner = root


## Where the bridges cross, each as the point on the water's middle and the course's heading:
## one every BRIDGE_EVERY metres, moved on a little where a gate is too near.
static func bridges(line: PackedVector2Array, gates: Array[Transform2D]) -> Array[Transform2D]:
	var length := 0.0
	for index in line.size() - 1:
		length += line[index].distance_to(line[index + 1])
	var found: Array[Transform2D] = []
	var along := BRIDGE_FIRST
	while along < length - 60.0:
		var spot := _along(line, along)
		if gates.all(func(gate: Transform2D) -> bool: return spot[0].distance_to(gate.origin) >= BRIDGE_GATE_CLEAR):
			found.append(Transform2D(spot[1], Vector2.ZERO, spot[0]))
			along += BRIDGE_EVERY
		else:
			along += 20.0
	return found


## Planks, rails, posts and ramps as one mesh. Local x runs across the water.
static func _bridge(root: Node3D, bridge: Transform2D, paint: Material) -> void:
	var wood := _vivid(Color(0.55, 0.36, 0.2))
	var dark := wood.darkened(0.35)
	var parts := {"points": PackedVector3Array(), "normals": PackedVector3Array(),
		"colours": PackedColorArray(), "order": PackedInt32Array()}
	var end := BRIDGE_POSTS + 1.0
	var half := BRIDGE_WIDTH / 2.0
	var plank := end * 2.0 / 26.0
	for index in 26:
		_box(parts, Vector3(-end + (index + 0.5) * plank, BRIDGE_DECK, 0.0),
			Vector3(plank - 0.08, 0.2, BRIDGE_WIDTH), wood if index % 2 == 0 else wood.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		var edge := side * (half - 0.15)
		# the beam under the planks and the hand rail over them
		_box(parts, Vector3(0.0, BRIDGE_DECK - 0.25, edge), Vector3(end * 2.0, 0.3, 0.25), dark)
		_box(parts, Vector3(0.0, BRIDGE_DECK + 1.0, edge), Vector3(end * 2.0, 0.15, 0.2), dark)
		for index in 9:
			_box(parts, Vector3(-end + index * end / 4.0, BRIDGE_DECK + 0.5, edge), Vector3(0.2, 1.0, 0.2), dark)
		for bank: float in [-1.0, 1.0]:
			var post := BRIDGE_DECK - SHORE_HEIGHT
			_box(parts, Vector3(bank * BRIDGE_POSTS, SHORE_HEIGHT + post / 2.0, edge),
				Vector3(0.45, post, 0.45), dark)
			# a brace from the post out under the deck
			_beam(parts, Vector3(bank * BRIDGE_POSTS, BRIDGE_DECK - 2.6, edge),
				Vector3(bank * (BRIDGE_POSTS - 2.4), BRIDGE_DECK - 0.35, edge), Vector2(0.22, 0.22), dark)
			_beam(parts, Vector3(bank * end, BRIDGE_DECK + 1.0, edge),
				Vector3(bank * BRIDGE_FOOT, LAND_HEIGHT + 1.0, edge), Vector2(0.15, 0.2), dark)
	for bank: float in [-1.0, 1.0]:
		_beam(parts, Vector3(bank * end, BRIDGE_DECK, 0.0), Vector3(bank * BRIDGE_FOOT, LAND_HEIGHT, 0.0),
			Vector2(0.2, BRIDGE_WIDTH), wood)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = parts.points
	arrays[Mesh.ARRAY_NORMAL] = parts.normals
	arrays[Mesh.ARRAY_COLOR] = parts.colours
	arrays[Mesh.ARRAY_INDEX] = parts.order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var title := "Bridge" if not root.has_node(^"Bridge") else "Bridge_%d" % root.get_child_count()
	_add(root, node, title, Vector3(bridge.origin.x, 0.0, bridge.origin.y))
	var along := Vector3(bridge.x.x, 0.0, bridge.x.y)
	node.basis = Basis(Vector3.UP.cross(along), Vector3.UP, along)


## A box lying from one point to another; thick is its height and depth.
static func _beam(parts: Dictionary, from: Vector3, to: Vector3, thick: Vector2, colour: Color) -> void:
	var along := to - from
	var basis := Basis(Vector3.BACK, atan2(along.y * signf(along.x), absf(along.x)))
	_box(parts, (from + to) / 2.0, Vector3(along.length(), thick.x, thick.y), colour, basis)


static func _box(parts: Dictionary, at: Vector3, size: Vector3, colour: Color,
		basis: Basis = Basis.IDENTITY) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays := box.get_mesh_arrays()
	var points: PackedVector3Array = parts.points
	var normals: PackedVector3Array = parts.normals
	var colours: PackedColorArray = parts.colours
	var order: PackedInt32Array = parts.order
	var start := points.size()
	for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		points.append(at + basis * point)
		colours.append(colour)
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		normals.append(basis * normal)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		order.append(start + index)
	parts.points = points
	parts.normals = normals
	parts.colours = colours
	parts.order = order


## A fence along each bank, with a way through now and then.
static func _fences(line: PackedVector2Array, gates: Array[Transform2D], length: float,
		taken: Dictionary, placed: Array[Dictionary]) -> void:
	for side in 2:
		var bank := 1.0 if side == 0 else -1.0
		for panel in floori(length / FENCE_PANEL):
			if (panel + side * 3) % FENCE_GAP_EVERY == 0:
				continue
			var spot := _along(line, (panel + 0.5) * FENCE_PANEL)
			var out := Vector2(-spot[1].y, spot[1].x) * bank
			_put(line, gates, taken, placed, "fence", spot[0] + out * (HALF_WIDTH + FENCE_AT),
				atan2(-out.x, -out.y), MODELS["fence"].scale[0])


## Reeds, lily pads and boulders along the water's edge. The raft passes over the very edge,
## so these are low or thin and have nothing to bump into.
static func _margins(line: PackedVector2Array, gates: Array[Transform2D], length: float,
		level_seed: int, placed: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	for side in 2:
		var bank := 1.0 if side == 0 else -1.0
		for step in floori(length / 15.0):
			rng.seed = hash([level_seed, "margin", side, step])
			var along := (step + 0.5) * 15.0 + rng.randf_range(-4.0, 4.0)
			var kind := rng.randi_range(0, 2)
			for index in rng.randi_range(3, 5):
				var spot := _along(line, along + rng.randf_range(-2.5, 2.5))
				var out := Vector2(-spot[1].y, spot[1].x) * bank
				var id: String = ["reeds", "lily", "rock_1"][kind]
				var d := rng.randf_range(-0.1, 0.5)
				var size := rng.randf_range(MODELS[id].scale[0], MODELS[id].scale[1])
				if kind == 1:
					d = rng.randf_range(-1.8, -0.5)
					if index == 0:
						id = "lily_flower"
				elif kind == 2:
					id = "rock_1" if rng.randf() < 0.5 else "rock_2"
					d = rng.randf_range(0.0, 0.9)
					size = rng.randf_range(0.9, 1.8)
				var at: Vector2 = spot[0] + out * (HALF_WIDTH + d)
				if _at_gate(gates, at, d):
					continue
				var item := _item(id, at, d, rng.randf_range(0.0, TAU), size)
				# pads float; the rest stands on the slope
				item.at.y = 0.04 if kind == 1 else maxf(_bank_height(d), 0.0)
				placed.append(item)


## Lays the pieces along both banks, stretch by stretch.
static func _pieces(line: PackedVector2Array, gates: Array[Transform2D], length: float, level_seed: int,
		taken: Dictionary, placed: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	var house := 0
	var tall := 0
	for stretch in floori(length / PIECE_LENGTH):
		rng.seed = hash([level_seed, "stretch", stretch])
		var pair: Array = PAIRS[stretch % PAIRS.size()]
		var swapped := (stretch / PAIRS.size()) % 2 == 1
		for side in 2:
			var bank := 1.0 if side == 0 else -1.0
			var name: String = pair[1 - side if swapped else side]
			# turned end for end half the time, so a piece does not look copied
			var turn := 1.0 if rng.randf() < 0.5 else -1.0
			for entry: Array in PIECES[name]:
				var id: String = entry[0]
				if id == "house":
					id = HOUSES[house % HOUSES.size()]
					house += 1
				elif id == "tall":
					id = ["windmill", "mill"][tall % 2]
					tall += 1
				elif id == "tree":
					id = _pick(TREES, rng)
				var along: float = (stretch + 0.5) * PIECE_LENGTH + float(entry[1]) * turn + rng.randf_range(-0.8, 0.8)
				var spot := _along(line, along)
				var out := Vector2(-spot[1].y, spot[1].x) * bank
				var at: Vector2 = spot[0] + out * (HALF_WIDTH + float(entry[2]) + rng.randf_range(-0.4, 0.6))
				# the models' front is +Z: turn it back towards the water
				var yaw := atan2(-out.x, -out.y)
				var file: String = MODELS[id].file
				if file.begins_with("trees/") or file.begins_with("other/fbx/Bush"):
					yaw = rng.randf_range(0.0, TAU)
				elif id != "fence":
					yaw += deg_to_rad(rng.randf_range(-12.0, 12.0))
				_put(line, gates, taken, placed, id, at, yaw,
					rng.randf_range(MODELS[id].scale[0], MODELS[id].scale[1]))


static func _backdrop(line: PackedVector2Array, gates: Array[Transform2D], length: float, level_seed: int,
		taken: Dictionary, placed: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	for row in BACKDROP.size():
		for side in 2:
			var bank := 1.0 if side == 0 else -1.0
			for step in floori(length / BACKDROP_STEP):
				rng.seed = hash([level_seed, "backdrop", row, side, step])
				var spot := _along(line, (step + 0.5 + 0.5 * row) * BACKDROP_STEP + rng.randf_range(-1.5, 1.5))
				var out := Vector2(-spot[1].y, spot[1].x) * bank
				var at: Vector2 = spot[0] + out * (HALF_WIDTH + float(BACKDROP[row]) + rng.randf_range(-2.0, 2.0))
				var id := _pick(TREES, rng)
				_put(line, gates, taken, placed, id, at, rng.randf_range(0.0, TAU),
					rng.randf_range(MODELS[id].scale[0], MODELS[id].scale[1]))


## Places a building, unless it would stand in the water, across a gate or in another.
static func _put(line: PackedVector2Array, gates: Array[Transform2D], taken: Dictionary,
		placed: Array[Dictionary], id: String, at: Vector2, yaw: float, size: float) -> void:
	var d := edge_distance(line, at)
	var radius: float = MODELS[id].base * size
	# the path stays walkable
	if not str(MODELS[id].file).begins_with("buildings/") and absf(d - PATH_AT) < PATH_WIDTH / 2.0 + 0.2:
		return
	if d < radius or _at_gate(gates, at, d) or _blocked(taken, at, radius):
		return
	_take(taken, at, radius)
	placed.append(_item(id, at, d, yaw, size))


static func _item(id: String, at: Vector2, d: float, yaw: float, size: float) -> Dictionary:
	var height := _bank_height(d)
	return {"model": id, "at": Vector3(at.x, height, at.y), "yaw": yaw, "scale": size}


## The waypoints on the ground, as (x, z).
static func _line(level: LevelRoot) -> PackedVector2Array:
	var line := PackedVector2Array()
	for waypoint in level.waypoints:
		line.append(Vector2(waypoint.position.x, waypoint.position.z))
	return line


## The point and heading this far along the line.
static func _along(line: PackedVector2Array, distance: float) -> Array[Vector2]:
	var left := distance
	for index in line.size() - 1:
		var span := line[index].distance_to(line[index + 1])
		if left <= span or index == line.size() - 2:
			var heading := (line[index + 1] - line[index]).normalized()
			return [line[index] + heading * left, heading]
		left -= span
	return [line[0], Vector2.UP]


static func _gates(level: LevelRoot) -> Array[Transform2D]:
	var nodes: Array[Node3D] = []
	nodes.assign(level.checkpoints)
	nodes.append(level.finish)
	var gates: Array[Transform2D] = []
	for node in nodes:
		# markers sit directly under an unmoved node, so their own transform is enough
		var forward := -node.transform.basis.z
		gates.append(Transform2D(Vector2(forward.x, forward.z), Vector2.ZERO,
			Vector2(node.position.x, node.position.z)))
	return gates


static func _at_gate(gates: Array[Transform2D], at: Vector2, d: float) -> bool:
	return gates.any(func(gate: Transform2D) -> bool:
		return d < 6.0 and at.distance_to(gate.origin) < HALF_WIDTH + 6.0 \
			and absf((at - gate.origin).dot(gate.x)) < GATE_CLEAR)


static func _blocked(taken: Dictionary, at: Vector2, radius: float) -> bool:
	var cell := Vector2i((at / 8.0).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for other: Vector3 in taken.get(cell + Vector2i(x, y), []):
				if at.distance_to(Vector2(other.x, other.y)) < radius + other.z:
					return true
	return false


static func _take(taken: Dictionary, at: Vector2, radius: float) -> void:
	var cell := Vector2i((at / 8.0).floor())
	if not taken.has(cell):
		taken[cell] = []
	(taken[cell] as Array).append(Vector3(at.x, at.y, radius))


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := rng.randf() * total
	for id: String in weights:
		roll -= float(weights[id])
		if roll <= 0.0:
			return id
	return weights.keys()[-1]
