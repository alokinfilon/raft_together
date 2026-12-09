extends SceneTree
## Builds the raft and the bear rider from simple shapes, so they are our own work:
##   godot --headless --path . --script res://tools/make_models.gd
## Writes art/models/raft_detailed.tscn and art/characters/bear_rider_v2.tscn.
## Both face -Z (forward) and stand with their feet or logs on y = 0. No physics, no scripts.

const FUR := Color(0.86, 0.5, 0.2)
const FUR_DARK := Color(0.62, 0.34, 0.13)
const CREAM := Color(0.96, 0.86, 0.68)
const PINK := Color(0.95, 0.55, 0.6)
const INK := Color(0.1, 0.07, 0.06)
const VEST := Color(0.92, 0.22, 0.16)
const VEST_STRIP := Color(1.0, 0.86, 0.2)
const LOG_A := Color(0.55, 0.36, 0.19)
const LOG_B := Color(0.47, 0.3, 0.16)
const LOG_END := Color(0.78, 0.6, 0.38)
const PLANK := Color(0.74, 0.54, 0.31)
const ROPE := Color(0.82, 0.7, 0.45)
const SAIL_RED := Color(0.9, 0.3, 0.25)
const SAIL_CREAM := Color(0.97, 0.92, 0.8)
const IRON := Color(0.25, 0.27, 0.3)
const BRASS := Color(0.95, 0.75, 0.25)

var _materials := {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/models")
	DirAccess.make_dir_recursive_absolute("res://art/characters")
	_save(_raft(), "res://art/models/raft_detailed.tscn")
	_save(_bear(), "res://art/characters/bear_rider_v2.tscn")
	quit()


func _save(root: Node3D, path: String) -> void:
	_own(root, root)
	var packed := PackedScene.new()
	if packed.pack(root) != OK or ResourceSaver.save(packed, path) != OK:
		push_error("could not save " + path)
	root.free()


func _own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		_own(child, root)


func _mat(color: Color, rough: float = 0.75, emit: float = 0.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [color, rough, emit]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	if emit > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emit
	_materials[key] = material
	return material


func _add(parent: Node3D, label: String, mesh: Mesh, color: Color, at: Vector3,
		turn: Vector3 = Vector3.ZERO, stretch: Vector3 = Vector3.ONE, rough: float = 0.75, emit: float = 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = _mat(color, rough, emit)
	node.position = at
	node.rotation_degrees = turn
	node.scale = stretch
	parent.add_child(node)
	return node


func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	return mesh


func _tube(radius: float, height: float, segments: int = 20) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	return mesh


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _ring(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 24
	mesh.ring_segments = 10
	return mesh


# ---- the raft: five lashed logs, deck boards, a striped sail, barrels and a lantern ----
func _raft() -> Node3D:
	var root := Node3D.new()
	root.name = "RaftDetailed"
	var logs := Node3D.new()
	logs.name = "Logs"
	root.add_child(logs)
	for index in 5:
		var x := -1.24 + 0.62 * index
		var wood := LOG_A if index % 2 == 0 else LOG_B
		# a little length variety, so the ends are not a straight wall
		var length := 4.0 - (0.12 if index % 2 == 1 else 0.0)
		_add(logs, "Log%d" % index, _tube(0.3, length, 16), wood, Vector3(x, 0.22, 0.0), Vector3(90, 0, 0))
		for end: float in [-1.0, 1.0]:
			var z: float = end * (length * 0.5 + 0.005)
			_add(logs, "End%d_%d" % [index, int(end)], _tube(0.27, 0.03, 16), LOG_END, Vector3(x, 0.22, z), Vector3(90, 0, 0))
			_add(logs, "Ring%d_%d" % [index, int(end)], _ring(0.07, 0.15), LOG_B, Vector3(x, 0.22, z + end * 0.02), Vector3(90, 0, 0))
	# rope lashings around every log, in two places
	var ropes := Node3D.new()
	ropes.name = "Ropes"
	root.add_child(ropes)
	for index in 5:
		for z: float in [-1.15, 1.15]:
			_add(ropes, "Rope%d_%s" % [index, str(z)], _ring(0.3, 0.345), ROPE, Vector3(-1.24 + 0.62 * index, 0.22, z), Vector3(0, 0, 0) + Vector3(90, 0, 0), Vector3.ONE, 0.95)
	# deck boards across the logs, and three cross beams
	var deck := Node3D.new()
	deck.name = "Deck"
	root.add_child(deck)
	for index in 7:
		var z := -1.5 + 0.5 * index
		var tone := PLANK if index % 2 == 0 else PLANK.darkened(0.08)
		_add(deck, "Board%d" % index, _box(Vector3(3.1, 0.07, 0.4)), tone, Vector3(0, 0.55, z))
	for z: float in [-1.6, 0.0, 1.6]:
		_add(deck, "Beam%s" % str(z), _box(Vector3(3.3, 0.1, 0.16)), LOG_B, Vector3(0, 0.46, z))
	# nails
	for index in 7:
		for x: float in [-1.4, 1.4]:
			_add(deck, "Nail%d_%s" % [index, str(x)], _ball(0.03), IRON, Vector3(x, 0.6, -1.5 + 0.5 * index), Vector3.ZERO, Vector3(1, 0.5, 1), 0.4)
	# mast, boom, striped sail, flag
	var mast := Node3D.new()
	mast.name = "Mast"
	mast.position = Vector3(0, 0.0, -1.3)
	root.add_child(mast)
	_add(mast, "Pole", _tube(0.07, 2.7, 10), LOG_B, Vector3(0, 1.9, 0))
	_add(mast, "Foot", _tube(0.16, 0.12, 14), LOG_B, Vector3(0, 0.62, 0))
	_add(mast, "Boom", _tube(0.04, 1.7, 8), LOG_B, Vector3(0, 1.1, 0.05), Vector3(0, 0, 90))
	_add(mast, "Yard", _tube(0.04, 1.7, 8), LOG_B, Vector3(0, 2.5, 0.05), Vector3(0, 0, 90))
	for band in 4:
		var color := SAIL_RED if band % 2 == 0 else SAIL_CREAM
		_add(mast, "Sail%d" % band, _box(Vector3(1.6, 0.35, 0.035)), color, Vector3(0, 1.28 + 0.35 * band, 0.05), Vector3.ZERO, Vector3.ONE, 0.9)
	_add(mast, "Top", _ball(0.1), BRASS, Vector3(0, 3.28, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	var flag := PrismMesh.new()
	flag.size = Vector3(0.5, 0.36, 0.03)
	_add(mast, "Flag", flag, VEST_STRIP, Vector3(0.28, 3.12, 0), Vector3(0, 0, -90), Vector3.ONE, 0.8)
	# two barrels with iron bands, and a lantern at the bow
	for side: float in [-1.0, 1.0]:
		var barrel := Node3D.new()
		barrel.name = "Barrel%d" % int(side)
		barrel.position = Vector3(side * 1.05, 0.88, 1.2)
		root.add_child(barrel)
		_add(barrel, "Body", _tube(0.28, 0.55, 16), LOG_A.lightened(0.1), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1))
		_add(barrel, "Belly", _ball(0.3), LOG_A.lightened(0.1), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.9, 1))
		for height: float in [-0.17, 0.17]:
			_add(barrel, "Band%s" % str(height), _ring(0.27, 0.3), IRON, Vector3(0, height, 0), Vector3.ZERO, Vector3.ONE, 0.4)
		_add(barrel, "Lid", _tube(0.24, 0.02, 16), LOG_END, Vector3(0, 0.29, 0))
	var post := Node3D.new()
	post.name = "Lantern"
	post.position = Vector3(0.0, 0.0, -1.85)
	root.add_child(post)
	_add(post, "Post", _tube(0.04, 0.9, 8), LOG_B, Vector3(0, 0.95, 0))
	_add(post, "Arm", _tube(0.025, 0.3, 6), LOG_B, Vector3(0, 1.38, 0.13), Vector3(90, 0, 0))
	_add(post, "Cage", _tube(0.1, 0.22, 10), IRON, Vector3(0, 1.26, 0.27), Vector3.ZERO, Vector3.ONE, 0.4)
	_add(post, "Flame", _ball(0.075), Color(1.0, 0.85, 0.4), Vector3(0, 1.26, 0.27), Vector3.ZERO, Vector3.ONE, 0.5, 1.6)
	_add(post, "Cap", _ball(0.1), IRON, Vector3(0, 1.38, 0.27), Vector3.ZERO, Vector3(1, 0.5, 1), 0.4)
	return root


# ---- the bear: sitting on a vest, goggles on the head, a paddle across the lap ----
func _bear() -> Node3D:
	var root := Node3D.new()
	root.name = "BearRiderV2"
	# body
	_add(root, "Body", _ball(0.5), FUR, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1.0, 1.1, 0.95))
	_add(root, "Belly", _ball(0.4), CREAM, Vector3(0, 0.6, -0.3), Vector3.ZERO, Vector3(0.85, 1.0, 0.45))
	_add(root, "Tail", _ball(0.14), CREAM, Vector3(0, 0.3, 0.5))
	# life vest: a band and two yellow stripes
	_add(root, "Vest", _tube(0.5, 0.38, 24), VEST, Vector3(0, 0.62, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.96), 0.7)
	for x: float in [-0.22, 0.22]:
		_add(root, "VestStripe%s" % str(x), _box(Vector3(0.1, 0.4, 0.04)), VEST_STRIP, Vector3(x, 0.62, -0.45), Vector3.ZERO, Vector3.ONE, 0.6)
	_add(root, "Buckle", _box(Vector3(0.14, 0.1, 0.04)), BRASS, Vector3(0, 0.62, -0.47), Vector3.ZERO, Vector3.ONE, 0.3)
	# head
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.42, -0.02)
	root.add_child(head)
	_add(head, "Skull", _ball(0.43), FUR, Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 1.0, 1.0))
	_add(head, "Muzzle", _ball(0.21), CREAM, Vector3(0, -0.1, -0.36), Vector3.ZERO, Vector3(1.05, 0.78, 0.9))
	_add(head, "Nose", _ball(0.075), INK, Vector3(0, -0.02, -0.55), Vector3.ZERO, Vector3(1.2, 0.85, 0.8), 0.3)
	_add(head, "Smile", _ring(0.1, 0.118), INK, Vector3(0, -0.17, -0.5), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.45))
	for side: float in [-1.0, 1.0]:
		var x: float = side * 0.19
		_add(head, "EyeWhite%d" % int(side), _ball(0.1), Color.WHITE, Vector3(x, 0.1, -0.36), Vector3.ZERO, Vector3(1, 1.1, 0.7), 0.3)
		_add(head, "Pupil%d" % int(side), _ball(0.055), INK, Vector3(x * 1.04, 0.1, -0.42), Vector3.ZERO, Vector3(1, 1.1, 0.6), 0.2)
		_add(head, "Glint%d" % int(side), _ball(0.02), Color.WHITE, Vector3(x * 1.04 + 0.02, 0.14, -0.455), Vector3.ZERO, Vector3.ONE, 0.2, 0.6)
		_add(head, "Cheek%d" % int(side), _ball(0.07), PINK, Vector3(side * 0.31, -0.08, -0.3), Vector3.ZERO, Vector3(1, 0.7, 0.35))
		_add(head, "EarOuter%d" % int(side), _ball(0.15), FUR, Vector3(side * 0.34, 0.37, 0.02))
		_add(head, "EarInner%d" % int(side), _ball(0.095), PINK, Vector3(side * 0.34, 0.37, -0.07), Vector3.ZERO, Vector3(1, 1, 0.5))
		_add(head, "Brow%d" % int(side), _box(Vector3(0.13, 0.03, 0.03)), FUR_DARK, Vector3(x, 0.24, -0.38), Vector3(0, 0, side * -10))
	# goggles pushed up on the forehead, with a strap around the head
	_add(head, "Strap", _tube(0.44, 0.07, 24), INK, Vector3(0, 0.27, 0.0), Vector3.ZERO, Vector3(1.1, 1.0, 1.0), 0.6)
	for side: float in [-1.0, 1.0]:
		_add(head, "GoggleRim%d" % int(side), _ring(0.075, 0.12), BRASS, Vector3(side * 0.15, 0.3, -0.4), Vector3(78, 0, 0), Vector3.ONE, 0.3)
		_add(head, "GoggleGlass%d" % int(side), _tube(0.085, 0.02, 16), Color(0.5, 0.85, 0.95), Vector3(side * 0.15, 0.3, -0.4), Vector3(78, 0, 0), Vector3.ONE, 0.1, 0.4)
	# arms, hands and the paddle
	for side: float in [-1.0, 1.0]:
		_add(root, "Arm%d" % int(side), _capsule(0.14, 0.62), FUR, Vector3(side * 0.56, 0.74, -0.25), Vector3(-55, 0, side * 14))
		_add(root, "Hand%d" % int(side), _ball(0.13), CREAM, Vector3(side * 0.5, 0.52, -0.55))
	_add(root, "PaddleShaft", _tube(0.035, 1.9, 10), LOG_B, Vector3(0, 0.52, -0.55), Vector3(0, 0, 90), Vector3.ONE, 0.8)
	for side: float in [-1.0, 1.0]:
		_add(root, "PaddleBlade%d" % int(side), _box(Vector3(0.42, 0.04, 0.26)), PLANK, Vector3(side * 0.98, 0.52, -0.55), Vector3(0, 0, 0), Vector3.ONE, 0.8)
	# legs stretched forward, with feet
	for side: float in [-1.0, 1.0]:
		_add(root, "Leg%d" % int(side), _capsule(0.17, 0.66), FUR, Vector3(side * 0.27, 0.2, -0.48), Vector3(90, 0, 0))
		_add(root, "Foot%d" % int(side), _ball(0.2), FUR_DARK, Vector3(side * 0.27, 0.2, -0.88), Vector3.ZERO, Vector3(0.95, 0.8, 1.1))
		_add(root, "Pad%d" % int(side), _ball(0.1), CREAM, Vector3(side * 0.27, 0.14, -1.03), Vector3.ZERO, Vector3(1, 0.5, 0.5))
	return root
