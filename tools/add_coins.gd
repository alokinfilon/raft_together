extends SceneTree
## Puts rows of coins along a level and gives its channel a stream surface that follows the
## bends: godot --headless --path . --script res://tools/add_coins.gd -- greybox_01
## Running it again replaces both.

const COIN := "res://scenes/pickups/pickup_coin.tscn"
const LIGHT := "res://art/coin/coin_light.res"
const ROW_EVERY := 45.0
const IN_ROW := 5
const APART := 3.0
## Where across the channel each row lies, in turn.
const ACROSS := [0.0, 3.0, -3.0, 1.8, -1.8]
## Metres of course kept free around obstacles and gates.
const CLEAR := 7.0
## Wide enough to reach under the bank walls.
const STREAM_HALF := 10.0


func _initialize() -> void:
	_lighten()
	var path := "res://scenes/levels/level_%s.tscn" % OS.get_cmdline_user_args()[0]
	var level := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as LevelRoot
	var line := PackedVector2Array()
	for waypoint in level.waypoints:
		line.append(Vector2(waypoint.position.x, waypoint.position.z))
	_stream(level, line)
	var count := _coins(level, line)
	level.collect()
	var packed := PackedScene.new()
	var ok := packed.pack(level) == OK and ResourceSaver.save(packed, path) == OK
	print("saved %s, %d coins" % [ok, count])
	level.free()
	quit()


## The model has far more triangles than a coin this small needs.
func _lighten() -> void:
	var model := (load("res://art/coin/coin.glb") as PackedScene).instantiate()
	var found := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, found.mesh.surface_get_arrays(0))
	importer.generate_lods(60.0, 25.0, [])
	var arrays := found.mesh.surface_get_arrays(0)
	# the finest level of detail that is at most about 1500 triangles
	for index in importer.get_surface_lod_count(0):
		arrays[Mesh.ARRAY_INDEX] = importer.get_surface_lod_indices(0, index)
		if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= 4500:
			break
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = (found.get_active_material(0) as BaseMaterial3D).albedo_texture
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	print("coin triangles ", (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	ResourceSaver.save(mesh, LIGHT)
	model.free()


func _coins(level: LevelRoot, line: PackedVector2Array) -> int:
	var pickups := level.get_node(^"Pickups")
	for old in pickups.get_children():
		if old.name.begins_with("Coin"):
			pickups.remove_child(old)
			old.free()
	var busy: Array[float] = []
	for node: Node3D in pickups.get_children():
		busy.append(_distance(line, node.position))
	for node: Node3D in level.get_node(^"Hazards").get_children():
		# the lines of rollers along the banks are nowhere near a coin
		if not node.name.begins_with("Rail"):
			busy.append(_distance(line, node.position))
	for gate: Node3D in level.checkpoints + [level.finish]:
		busy.append(_distance(line, gate.position))
	var length := _distance(line, level.finish.position)
	var coin := load(COIN) as PackedScene
	var count := 0
	var row := 0
	var start := 30.0
	while start + IN_ROW * APART < length:
		for index in IN_ROW:
			var distance := start + index * APART
			if busy.any(func(other: float) -> bool: return absf(other - distance) < CLEAR):
				continue
			var spot := _along(line, distance)
			var node := coin.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
			count += 1
			node.name = "Coin%d" % count
			pickups.add_child(node)
			node.owner = level
			var across: float = ACROSS[row % ACROSS.size()]
			var at: Vector2 = spot[0] + Vector2(-spot[1].y, spot[1].x) * across
			node.position = Vector3(at.x, 0.0, at.y)
		row += 1
		start += ROW_EVERY
	return count


## Replaces the flat sheet of water by a ribbon along the course, with metres across and
## along in its UV so the current can follow it.
func _stream(level: LevelRoot, line: PackedVector2Array) -> void:
	var sides: Array[PackedVector2Array] = []
	for sign_: float in [1.0, -1.0]:
		var moved := PackedVector2Array()
		for index in line.size():
			var before := (line[index] - line[maxi(index - 1, 0)]).normalized()
			var after := (line[mini(index + 1, line.size() - 1)] - line[index]).normalized()
			before = after if before == Vector2.ZERO else before
			after = before if after == Vector2.ZERO else after
			var side := Vector2(after.y, -after.x)
			var corner := (Vector2(before.y, -before.x) + side).normalized()
			moved.append(line[index] + corner * (sign_ * STREAM_HALF / maxf(corner.dot(side), 0.2)))
		sides.append(moved)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	for index in line.size() - 1:
		var span := line[index].distance_to(line[index + 1])
		var steps := ceili(span / 4.0)
		for step in steps:
			var corners := {}
			for end in 2:
				var t := float(step + end) / steps
				for side in 2:
					var at := sides[side][index].lerp(sides[side][index + 1], t)
					corners[Vector2i(side, end)] = [Vector3(at.x, 0.0, at.y), Vector2(side * 2.0 * STREAM_HALF, along + span * t)]
			for key: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var corner: Array = corners[key]
				var point: Vector3 = corner[0]
				tool.set_normal(Vector3.UP)
				tool.set_uv(corner[1])
				tool.add_vertex(point)
		along += span
	var mesh := tool.commit()
	mesh.surface_set_material(0, load("res://art/water/water_stream.tres") as Material)
	var water := level.get_node(^"Course/Water") as MeshInstance3D
	water.mesh = mesh
	water.position = Vector3.ZERO


## Metres along the course to the point nearest this one.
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
