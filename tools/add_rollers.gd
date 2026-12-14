extends SceneTree
## Makes the spiked hazards and puts them in a level: groups of rollers along both banks,
## and turning rings and crosses out on the water.
##   godot --headless --path . --script res://tools/add_rollers.gd -- greybox_01
## With no level named it only remakes the hazards themselves.
## Two more arguments set the metres between spinners and between groups of rollers.
## Running it again replaces them. Run add_coins afterwards, so no coin sits on one.

const FOLDER := "res://art/obsticle/"
const DEFINITION := "res://data/hazards/hazard_river_roller.tres"
const CROSS_SCENE := "res://scenes/hazards/hazard_spinner_cross.tscn"
const RING_SCENE := "res://scenes/hazards/hazard_spinner_ring.tscn"
const HALF_WIDTH := 9.0

## The roller model is 0.95 long along Z, with its axis a little under the origin.
const ROLLER_SIZE := 5.2
const ROLLER_APART := 5.3
const IN_STRETCH := 3
## Open bank between one group of rollers and the next on the same side.
const RAIL_GAP := 32.0
## How far from the middle of the river the lines of rollers lie.
const RAIL_AT := 8.15
const RAIL_FROM := 30.0

const CROSS_SIZE := 4.8
const RING_SIZE := 4.6
const SPINNER_AT := 5.2
## The wheel's still middle, as shares of its width: the hub, and the spokes on the diagonals.
const HUB := 0.17
const SPOKE_END := 0.3
const SPOKE_HALF := 0.05
## One solid colour for each part of the ring: the model's picture has patchy shadows in it.
const BODY := Color(0.82, 0.3, 0.86)
const SPIKE := Color(0.96, 0.95, 0.93)
const JOINT := Color(0.78, 0.66, 0.16)
const METAL := Color(0.34, 0.33, 0.35)
## How much brighter than its picture the still middle is: the picture's bronze is very dark.
const MIDDLE_LIGHT := 2.2
const SPINNER_FIRST := 90.0
const SPINNER_EVERY := 70.0
## Metres of course kept free around gates and other obstacles.
const CLEAR := 14.0


func _initialize() -> void:
	var roller := _lighten("straight_obsticle", "roller_light", Vector3(0.0, -0.03, 0.0),
		Basis(Vector3.RIGHT, -PI / 2.0), 3600,
		func(p: Vector3) -> bool: return Vector2(p.x, p.y).length() < 0.22 and absf(p.z) < 0.49)
	var cross := _lighten("ratating", "cross_light", Vector3.ZERO, Basis.IDENTITY, 9000,
		func(p: Vector3) -> bool: return Vector2(p.x, p.z).length() < 0.53)
	var ring := _lighten("circular", "ring_light", Vector3.ZERO, Basis(Vector3.RIGHT, -PI / 2.0), 10500,
		func(p: Vector3) -> bool: return Vector2(p.x, p.y).length() < 0.52)
	var arms: Array[Shape3D] = [_box(Vector3(CROSS_SIZE * 0.9, 1.4, 0.9)), _box(Vector3(0.9, 1.4, CROSS_SIZE * 0.9))]
	_save_spinner(CROSS_SCENE, "SpinnerCross", cross, CROSS_SIZE, arms, 8.0)
	var round := CylinderShape3D.new()
	round.radius = RING_SIZE * 0.44
	round.height = 1.4
	var outer := _even(_part(ring, "ring_light", false), "ring_light")
	_save_spinner(RING_SCENE, "SpinnerRing", outer, RING_SIZE, [round], 10.0, _part(ring, "ring_hub", true))
	if OS.get_cmdline_user_args().is_empty():
		quit()
		return

	var path := "res://scenes/levels/level_%s.tscn" % OS.get_cmdline_user_args()[0]
	var level := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as LevelRoot
	var hazards := level.get_node(^"Hazards")
	for old in hazards.get_children():
		if ["Roller", "Rail", "Spinner"].any(func(start: String) -> bool: return old.name.begins_with(start)):
			hazards.remove_child(old)
			old.free()
	var line := PackedVector2Array()
	for waypoint in level.waypoints:
		line.append(Vector2(waypoint.position.x, waypoint.position.z))
	var spinners := _spinners(level, line)
	var rails := _rails(level, line, roller)
	level.collect()
	var packed := PackedScene.new()
	var ok := packed.pack(level) == OK and ResourceSaver.save(packed, path) == OK
	print("saved %s, %d spinners, %d stretches of rollers" % [ok, spinners, rails])
	level.free()
	quit()


func _argument(index: int, otherwise: float) -> float:
	var arguments := OS.get_cmdline_user_args()
	return arguments[index].to_float() if arguments.size() > index else otherwise


func _box(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


## A model centred on centre, turned by stand, without the stray specks the models carry
## and with at most most indices where the simplifier can reach that.
func _lighten(source: String, target: String, centre: Vector3, stand: Basis, most: int,
		keep: Callable) -> ArrayMesh:
	var model := (load(FOLDER + source + ".glb") as PackedScene).instantiate()
	var found := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := found.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for first in range(0, order.size(), 3):
		var middle := (points[order[first]] + points[order[first + 1]] + points[order[first + 2]]) / 3.0 - centre
		if keep.call(middle):
			kept.append_array([order[first], order[first + 1], order[first + 2]])
	arrays[Mesh.ARRAY_INDEX] = kept
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(60.0, 25.0, [])
	for index in importer.get_surface_lod_count(0):
		arrays[Mesh.ARRAY_INDEX] = importer.get_surface_lod_indices(0, index)
		if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= most:
			break
	var turned: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index in turned.size():
		turned[index] = stand * (turned[index] - centre)
	arrays[Mesh.ARRAY_VERTEX] = turned
	arrays[Mesh.ARRAY_NORMAL] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = (found.get_active_material(0) as BaseMaterial3D).albedo_texture
	# the models come darker than the bright scene they sit in
	paint.albedo_color = Color(1.35, 1.35, 1.35)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	print(target, " triangles ", (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	var path := FOLDER + target + ".res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	model.free()
	return mesh


func _zone(title: String) -> HazardComponent:
	var zone := HazardComponent.new()
	zone.name = title
	zone.collision_layer = PhysicsLayers.HAZARD
	zone.definition = load(DEFINITION) as HazardDefinition
	return zone


func _still(middle: Vector3) -> bool:
	var from_axis := Vector2(middle.x, middle.z).length()
	var from_spoke := minf(absf(middle.x - middle.z), absf(middle.x + middle.z)) / sqrt(2.0)
	return from_axis < HUB or (from_axis < SPOKE_END and from_spoke < SPOKE_HALF)


## The still middle of the wheel, or everything round it, saved as its own mesh.
func _part(whole: ArrayMesh, target: String, still: bool) -> ArrayMesh:
	var arrays := whole.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var built := SurfaceTool.new()
	built.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for first in range(0, order.size(), 3):
		var middle := (points[order[first]] + points[order[first + 1]] + points[order[first + 2]]) / 3.0
		if _still(middle) != still:
			continue
		for corner in 3:
			built.set_uv(uvs[order[first + corner]])
			built.add_vertex(points[order[first + corner]])
	built.index()
	var mesh := built.commit()
	var paint := whole.surface_get_material(0)
	if still:
		paint = paint.duplicate()
		(paint as BaseMaterial3D).albedo_color = Color(MIDDLE_LIGHT, MIDDLE_LIGHT, MIDDLE_LIGHT)
	mesh.surface_set_material(0, paint)
	var path := FOLDER + target + ".res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	return mesh


## The same shape in solid colours, told apart by what the picture shows at each triangle,
## with light from straight above so that nothing changes as it turns.
func _even(textured: ArrayMesh, target: String) -> ArrayMesh:
	var picture := ((textured.surface_get_material(0) as BaseMaterial3D).albedo_texture).get_image()
	if picture.is_compressed():
		picture.decompress()
	var arrays := textured.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals := {}
	for first in range(0, order.size(), 3):
		var a := points[order[first]]
		var face := (points[order[first + 2]] - a).cross(points[order[first + 1]] - a)
		for corner in 3:
			var key := Vector3i((points[order[first + corner]] * 1000.0).round())
			normals[key] = (normals.get(key, Vector3.ZERO) as Vector3) + face
	var built := SurfaceTool.new()
	built.begin(Mesh.PRIMITIVE_TRIANGLES)
	for first in range(0, order.size(), 3):
		var colour := _kind(picture, uvs[order[first]], uvs[order[first + 1]], uvs[order[first + 2]])
		for corner in 3:
			var point := points[order[first + corner]]
			var up := (normals[Vector3i((point * 1000.0).round())] as Vector3).normalized().y
			var light := 0.82 + 0.18 * up
			built.set_color(Color(colour.r * light, colour.g * light, colour.b * light))
			built.add_vertex(point)
	built.index()
	var mesh := built.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	mesh.surface_set_material(0, paint)
	var path := FOLDER + target + ".res"
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	return mesh


## Which part a triangle belongs to: the colour most of its samples show.
func _kind(picture: Image, a: Vector2, b: Vector2, c: Vector2) -> Color:
	var votes := {}
	var middle := (a + b + c) / 3.0
	for at: Vector2 in [middle, a.lerp(middle, 0.4), b.lerp(middle, 0.4), c.lerp(middle, 0.4)]:
		var seen := picture.get_pixel(clampi(int(at.x * picture.get_width()), 0, picture.get_width() - 1),
			clampi(int(at.y * picture.get_height()), 0, picture.get_height() - 1))
		var kind := METAL if seen.s < 0.3 and seen.v > 0.12 else BODY
		if seen.s > 0.3 and seen.h > 0.68 and seen.h < 0.98:
			kind = BODY
		elif seen.s > 0.4 and seen.h > 0.07 and seen.h < 0.2:
			kind = JOINT
		elif seen.s < 0.3 and seen.v > 0.3:
			kind = SPIKE
		votes[kind] = int(votes.get(kind, 0)) + 1
	var best := METAL
	var most := 0
	for kind: Color in votes:
		if votes[kind] > most:
			most = votes[kind]
			best = kind
	return best


## A hazard that turns, shapes and all.
func _save_spinner(path: String, title: String, mesh: ArrayMesh, size: float,
		shapes: Array[Shape3D], period: float, fixed: ArrayMesh = null) -> void:
	var mover := TurnMoverComponent.new()
	mover.name = title
	mover.period_seconds = period
	mover.reach = size / 2.0
	var zone := _zone("Hazard")
	_own(mover, mover, zone)
	mover.carries = zone
	for index in shapes.size():
		var holder := CollisionShape3D.new()
		holder.name = "Shape%d" % index
		holder.shape = shapes[index]
		holder.position.y = 0.6
		_own(mover, zone, holder)
	var shown := MeshInstance3D.new()
	shown.name = "Visual"
	shown.mesh = mesh
	shown.position.y = 0.6
	shown.scale = Vector3.ONE * size
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = 120.0
	_own(mover, zone, shown)
	if fixed != null:
		var middle := shown.duplicate() as MeshInstance3D
		middle.name = "Middle"
		middle.mesh = fixed
		_own(mover, zone, middle)
		mover.turns = shown
	var packed := PackedScene.new()
	packed.pack(mover)
	ResourceSaver.save(packed, path)
	mover.free()


func _own(root: Node, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = root


## Rings and crosses in turn, now on one side and now on the other.
func _spinners(level: LevelRoot, line: PackedVector2Array) -> int:
	var hazards := level.get_node(^"Hazards")
	var busy: Array[float] = []
	for node: Node3D in hazards.get_children():
		busy.append(_distance(line, node.position))
	for gate: Node3D in level.checkpoints + [level.finish]:
		busy.append(_distance(line, gate.position))
	var end := _distance(line, level.finish.position) - CLEAR
	var count := 0
	var along := SPINNER_FIRST
	while along < end:
		if busy.any(func(at: float) -> bool: return absf(at - along) < CLEAR):
			along += 4.0
			continue
		var spot := _along(line, along)
		var side := 1.0 if count % 2 == 0 else -1.0
		var at: Vector2 = spot[0] + Vector2(-spot[1].y, spot[1].x) * side * SPINNER_AT
		var node := (load(CROSS_SCENE if count % 3 != 2 else RING_SCENE) as PackedScene).instantiate(
			PackedScene.GEN_EDIT_STATE_INSTANCE) as TurnMoverComponent
		count += 1
		node.name = "Spinner%d" % count
		hazards.add_child(node)
		node.owner = level
		node.position = Vector3(at.x, 0.0, at.y)
		node.phase = fposmod(count * 0.37, 1.0)
		along += _argument(1, SPINNER_EVERY)
	return count


## Groups of rollers along both banks. Each group of them is one hazard and one draw.
func _rails(level: LevelRoot, line: PackedVector2Array, roller: ArrayMesh) -> int:
	var hazards := level.get_node(^"Hazards")
	var end := _distance(line, level.finish.position) - 4.0
	var box := _box(Vector3(1.0, 1.4, ROLLER_APART - 0.4))
	var count := 0
	for side: float in [-1.0, 1.0]:
		# the two banks are out of step, so one side is open while the other is not
		var along := RAIL_FROM + (0.0 if side < 0.0 else (IN_STRETCH * ROLLER_APART + _argument(2, RAIL_GAP)) / 2.0)
		while along < end:
			var places: Array[Transform3D] = []
			while places.size() < IN_STRETCH and along < end:
				var spot := _along(line, along)
				var at: Vector2 = spot[0] + Vector2(-spot[1].y, spot[1].x) * side * RAIL_AT
				places.append(Transform3D(Basis(Vector3.UP, atan2(-spot[1].x, -spot[1].y)),
					Vector3(at.x, 0.75, at.y)))
				along += ROLLER_APART
			along += _argument(2, RAIL_GAP)
			var middle := Vector3.ZERO
			for place in places:
				middle += place.origin / places.size()
			middle.y = 0.0
			count += 1
			var zone := _zone("Rail%d" % count)
			zone.position = middle
			_own(level, hazards, zone)
			for index in places.size():
				var holder := CollisionShape3D.new()
				holder.name = "Shape%d" % index
				holder.shape = box
				holder.transform = places[index]
				holder.position -= middle
				_own(level, zone, holder)
			var shown := MultiMeshInstance3D.new()
			shown.name = "Visual"
			shown.set_script(load("res://src/gameplay/vfx/roller_row.gd"))
			shown.set("roller", roller)
			shown.set("size", ROLLER_SIZE)
			shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shown.visibility_range_end = 130.0
			_own(level, zone, shown)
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
