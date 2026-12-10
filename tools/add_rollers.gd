extends SceneTree
## Makes the spiked-roller hazards and puts them along a level's banks:
##   godot --headless --path . --script res://tools/add_rollers.gd -- greybox_01
## Running it again replaces them. Run add_coins afterwards, so no coin sits on one.

const MODEL := "res://art/obsticle/straight_obsticle.glb"
const LIGHT := "res://art/obsticle/roller_light.res"
const DEFINITION := "res://data/hazards/hazard_river_roller.tres"
const ACROSS_SCENE := "res://scenes/hazards/hazard_roller_across.tscn"
const POST_SCENE := "res://scenes/hazards/hazard_roller_upright.tscn"
const HALF_WIDTH := 10.0
## The model's roller is 0.95 long along Z, with its axis a little under the origin.
const AXIS := Vector3(0.0, -0.03, 0.0)
const LENGTH := 0.95
const ACROSS_SCALE := 5.5
const UPRIGHT_SCALE := 4.2
const FIRST := 95.0
const EVERY := 85.0
## Metres of course kept free around gates, other obstacles and just after a checkpoint.
const CLEAR := 18.0


func _initialize() -> void:
	var mesh := _lighten()
	# across: a roller lying on the water, out from the bank
	_save_scene(ACROSS_SCENE, "RollerAcross", mesh, ACROSS_SCALE, 0.4,
		Basis(Vector3.BACK, -PI / 2.0), _box(Vector3(LENGTH * ACROSS_SCALE, 1.6, 1.3)))
	# upright: a roller standing like a post
	var round := CylinderShape3D.new()
	round.radius = 0.75
	round.height = LENGTH * UPRIGHT_SCALE
	_save_scene(POST_SCENE, "RollerUpright", mesh, UPRIGHT_SCALE, LENGTH * UPRIGHT_SCALE / 2.0 - 0.3,
		Basis.IDENTITY, round)
	var path := "res://scenes/levels/level_%s.tscn" % OS.get_cmdline_user_args()[0]
	var level := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as LevelRoot
	var count := _place(level)
	level.collect()
	var packed := PackedScene.new()
	var ok := packed.pack(level) == OK and ResourceSaver.save(packed, path) == OK
	print("saved %s, %d rollers" % [ok, count])
	level.free()
	quit()


func _box(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


## The roller alone, centred on its axis with the axis upright, and with fewer triangles.
## The model carries stray specks around it, which are left out.
func _lighten() -> ArrayMesh:
	var model := (load(MODEL) as PackedScene).instantiate()
	var found := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := found.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for first in range(0, order.size(), 3):
		var middle := (points[order[first]] + points[order[first + 1]] + points[order[first + 2]]) / 3.0 - AXIS
		if Vector2(middle.x, middle.y).length() < 0.22 and absf(middle.z) < 0.49:
			kept.append_array([order[first], order[first + 1], order[first + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(60.0, 25.0, [])
	for index in importer.get_surface_lod_count(0):
		arrays[Mesh.ARRAY_INDEX] = importer.get_surface_lod_indices(0, index)
		if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= 9000:
			break
	var stand := Basis(Vector3.RIGHT, -PI / 2.0)
	var turned: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in turned.size():
		turned[index] = stand * (turned[index] - AXIS)
	arrays[Mesh.ARRAY_VERTEX] = turned
	arrays[Mesh.ARRAY_TANGENT] = null
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = (found.get_active_material(0) as BaseMaterial3D).albedo_texture
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	print("roller triangles ", (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	ResourceSaver.save(mesh, LIGHT)
	mesh.take_over_path(LIGHT)
	model.free()
	return mesh


## A hazard whose roller turns about its own axis. pivot lays that axis over.
func _save_scene(path: String, title: String, mesh: ArrayMesh, size: float, height: float,
		pivot_basis: Basis, shape: Shape3D) -> void:
	var zone := HazardComponent.new()
	zone.name = title
	zone.collision_layer = PhysicsLayers.HAZARD
	zone.definition = load(DEFINITION) as HazardDefinition
	var holder := CollisionShape3D.new()
	holder.name = "Shape"
	holder.shape = shape
	holder.position.y = height
	_own(zone, zone, holder)
	var pivot := Node3D.new()
	pivot.name = "Visual"
	pivot.transform = Transform3D(pivot_basis, Vector3(0.0, height, 0.0))
	_own(zone, zone, pivot)
	var spinner := Node3D.new()
	spinner.name = "Spinner"
	spinner.set_script(load("res://src/gameplay/vfx/spinner.gd"))
	spinner.set("speed", 2.5)
	_own(zone, pivot, spinner)
	var shown := MeshInstance3D.new()
	shown.name = "Roller"
	shown.mesh = mesh
	shown.scale = Vector3.ONE * size
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 110.0
	_own(zone, spinner, shown)
	var packed := PackedScene.new()
	packed.pack(zone)
	ResourceSaver.save(packed, path)
	zone.free()


func _own(root: Node, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = root


## Banks in turn, lying and standing in turn.
func _place(level: LevelRoot) -> int:
	var hazards := level.get_node(^"Hazards")
	for old in hazards.get_children():
		if old.name.begins_with("Roller"):
			hazards.remove_child(old)
			old.free()
	var line := PackedVector2Array()
	for waypoint in level.waypoints:
		line.append(Vector2(waypoint.position.x, waypoint.position.z))
	var others: Array[float] = []
	for node: Node3D in hazards.get_children():
		others.append(_distance(line, node.position))
	var gates: Array[float] = []
	for gate: Node3D in level.checkpoints + [level.finish]:
		gates.append(_distance(line, gate.position))
	var end := _distance(line, level.finish.position) - CLEAR
	var count := 0
	var along := FIRST
	while along < end:
		var free := not others.any(func(at: float) -> bool: return absf(at - along) < CLEAR) \
			and not gates.any(func(at: float) -> bool: return along > at - CLEAR and along < at + CLEAR * 1.5)
		if not free:
			along += 6.0
			continue
		var upright := count % 2 == 1
		var side := 1.0 if (count / 2 + count) % 2 == 0 else -1.0
		var spot := _along(line, along)
		var out := Vector2(-spot[1].y, spot[1].x) * side
		var inset := 1.7 if upright else LENGTH * ACROSS_SCALE / 2.0
		var at: Vector2 = spot[0] + out * (HALF_WIDTH - inset)
		var node := (load(POST_SCENE if upright else ACROSS_SCENE) as PackedScene).instantiate(
			PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		count += 1
		node.name = "Roller%d" % count
		hazards.add_child(node)
		node.owner = level
		node.position = Vector3(at.x, 0.0, at.y)
		node.rotation.y = atan2(-spot[1].x, -spot[1].y)
		along += EVERY
	return count


func _distance(line: PackedVector2Array, at: Vector3) -> float:
	var point := Vector2(at.x, at.z)
	var best := INF
	var result := 0.0
	var run := 0.0
	for index in line.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(point, line[index], line[index + 1])
		if point.distance_to(near) < best:
			best = point.distance_to(near)
			result = run + line[index].distance_to(near)
		run += line[index].distance_to(line[index + 1])
	return result


func _along(line: PackedVector2Array, distance: float) -> Array[Vector2]:
	var left := distance
	for index in line.size() - 1:
		var span := line[index].distance_to(line[index + 1])
		if left <= span or index == line.size() - 2:
			var heading := (line[index + 1] - line[index]).normalized()
			return [line[index] + heading * left, heading]
		left -= span
	return [line[0], Vector2.UP]
