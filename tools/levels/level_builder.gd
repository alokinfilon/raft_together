extends RefCounted
## Builds a grey-box level along a line: water, banks, buoys, start, checkpoints, finish.
## A starting point only. Edit the saved scene by hand afterwards and press Collect.

const BANK_THICKNESS := 2.0
const BANK_HEIGHT := 4.0
const GATE_DEPTH := 1.0
## Well above the camera, so a gate never fills the screen.
const GATE_HEIGHT := 7.5


## points are (x, z) along the middle of the channel, running towards -z. The raft starts
## at z = 0, so the first point lies behind it. Distances are measured along the line.
static func build(title: String, points: PackedVector2Array, width: float,
		checkpoint_distances: Array, finish_distance: float) -> LevelRoot:
	var root := LevelRoot.new()
	root.name = title
	var water_paint := load("res://art/water/water.tres") as Material
	var sand := _paint(Color(0.86, 0.74, 0.47))
	var red := _paint(Color(0.9, 0.3, 0.25))

	var low := points[0]
	var high := points[0]
	for point in points:
		low = low.min(point)
		high = high.max(point)
	var margin := width / 2.0 + BANK_THICKNESS
	low -= Vector2(margin, margin)
	high += Vector2(margin, margin)
	root.play_bounds = AABB(Vector3(low.x, -2.0, low.y), Vector3(high.x - low.x, 4.0, high.y - low.y))

	var start := _add(root, root, Marker3D.new(), "Start") as Marker3D
	var course := _add(root, root, Node3D.new(), "Course")
	var water := PlaneMesh.new()
	water.size = high - low + Vector2(40, 40)
	water.material = water_paint
	_mesh(root, course, "Water", water, Vector3((low.x + high.x) / 2.0, 0.0, (low.y + high.y) / 2.0))

	var banks := _add(root, course, StaticBody3D.new(), "Banks") as StaticBody3D
	banks.collision_layer = PhysicsLayers.ENVIRONMENT
	banks.collision_mask = 0
	var left := _offset(points, width / 2.0 + BANK_THICKNESS / 2.0)
	var right := _offset(points, -(width / 2.0 + BANK_THICKNESS / 2.0))
	for index in points.size() - 1:
		_wall(root, banks, "Left%d" % index, left[index], left[index + 1], sand)
		_wall(root, banks, "Right%d" % index, right[index], right[index + 1], sand)
	_wall(root, banks, "Back", left[0], right[0], sand)
	_wall(root, banks, "Far", left[-1], right[-1], sand)

	var decoration := _add(root, root, Node3D.new(), "Decoration")
	var buoy := SphereMesh.new()
	buoy.radius = 0.4
	buoy.height = 0.8
	# a course has hundreds of these: keep them cheap, and drop the far ones
	buoy.radial_segments = 8
	buoy.rings = 4
	buoy.material = red
	var total := _length(points)
	var distance := 20.0
	var number := 0
	while distance < total - 5.0:
		var at := _at(points, distance)
		var side := Vector3(cos(at.yaw), 0.0, -sin(at.yaw)) * (width * 0.3)
		_mesh(root, decoration, "BuoyL%d" % number, buoy, at.position - side + Vector3(0, 0.2, 0)).visibility_range_end = 90.0
		_mesh(root, decoration, "BuoyR%d" % number, buoy, at.position + side + Vector3(0, 0.2, 0)).visibility_range_end = 90.0
		distance += 10.0
		number += 1

	var markers := _add(root, root, Node3D.new(), "Markers")
	for index in checkpoint_distances.size():
		var checkpoint := CheckpointMarker.new()
		_gate(root, markers, checkpoint, "Checkpoint%d" % (index + 1),
			_at(points, checkpoint_distances[index]), width, _paint(Color(0.98, 0.8, 0.2)))
	_gate(root, markers, FinishZone.new(), "Finish", _at(points, finish_distance), width, _paint(Color(0.95, 0.95, 0.95)))

	var line := _add(root, root, Node3D.new(), "Waypoints")
	for index in points.size():
		var waypoint := _add(root, line, Marker3D.new(), "W%d" % index) as Marker3D
		waypoint.position = Vector3(points[index].x, 0.0, points[index].y)
	start.position = Vector3.ZERO
	root.collect()
	return root


## Writes the scene. Returns the packed scene, or null.
static func save(root: LevelRoot, path: String) -> PackedScene:
	var packed := PackedScene.new()
	if packed.pack(root) != OK or ResourceSaver.save(packed, path) != OK:
		return null
	packed.take_over_path(path)
	return packed


static func _paint(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	return material


static func _add(root: Node, parent: Node, node: Node, title: String) -> Node:
	node.name = title
	parent.add_child(node)
	node.owner = root
	return node


static func _mesh(root: Node, parent: Node, title: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var instance := _add(root, parent, MeshInstance3D.new(), title) as MeshInstance3D
	instance.mesh = mesh
	instance.position = at
	return instance


static func _wall(root: Node, body: Node, title: String, from: Vector2, to: Vector2, paint: Material) -> void:
	var along := to - from
	var middle := (from + to) / 2.0
	var yaw := atan2(-along.x, -along.y)
	var size := Vector3(BANK_THICKNESS, BANK_HEIGHT, along.length() + BANK_THICKNESS)
	var holder := _add(root, body, CollisionShape3D.new(), title) as CollisionShape3D
	var box := BoxShape3D.new()
	box.size = size
	holder.shape = box
	holder.position = Vector3(middle.x, 1.0, middle.y)
	holder.rotation.y = yaw
	var looks := BoxMesh.new()
	looks.size = Vector3(size.x, 1.6, size.z)
	looks.material = paint
	var shown := _mesh(root, body, title + "Mesh", looks, Vector3(middle.x, 0.4, middle.y))
	shown.rotation.y = yaw


static func _gate(root: Node, parent: Node, gate: Area3D, title: String, at: RaftPose, width: float,
		paint: Material) -> void:
	_add(root, parent, gate, title)
	gate.position = at.position
	gate.rotation.y = at.yaw
	gate.collision_layer = PhysicsLayers.RUN_TRIGGER
	gate.collision_mask = PhysicsLayers.MASKS[PhysicsLayers.RUN_TRIGGER]
	var holder := _add(root, gate, CollisionShape3D.new(), "Shape") as CollisionShape3D
	var box := BoxShape3D.new()
	box.size = Vector3(width, 2.0, GATE_DEPTH)
	holder.shape = box
	holder.position.y = 1.0
	var post := BoxMesh.new()
	post.size = Vector3(0.6, GATE_HEIGHT, 0.6)
	post.material = paint
	_mesh(root, gate, "PostLeft", post, Vector3(-width / 2.0 + 0.5, GATE_HEIGHT / 2.0, 0))
	_mesh(root, gate, "PostRight", post, Vector3(width / 2.0 - 0.5, GATE_HEIGHT / 2.0, 0))
	var bar := BoxMesh.new()
	bar.size = Vector3(width - 1.0, 0.5, 0.3)
	bar.material = paint
	_mesh(root, gate, "Bar", bar, Vector3(0, GATE_HEIGHT, 0))


static func _length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in points.size() - 1:
		total += points[index].distance_to(points[index + 1])
	return total


## The place and heading this far along the line.
static func _at(points: PackedVector2Array, distance: float) -> RaftPose:
	var left := distance
	for index in points.size() - 1:
		var span := points[index].distance_to(points[index + 1])
		if left <= span or index == points.size() - 2:
			var along := (points[index + 1] - points[index]).normalized()
			var point := points[index] + along * left
			return RaftPose.new(Vector3(point.x, 0.0, point.y), atan2(-along.x, -along.y))
		left -= span
	return RaftPose.new()


## The line moved sideways, corners joined.
static func _offset(points: PackedVector2Array, by: float) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for index in points.size():
		var before := (points[index] - points[maxi(index - 1, 0)]).normalized()
		var after := (points[mini(index + 1, points.size() - 1)] - points[index]).normalized()
		if before == Vector2.ZERO:
			before = after
		if after == Vector2.ZERO:
			after = before
		var side_before := Vector2(before.y, -before.x)
		var side_after := Vector2(after.y, -after.x)
		var corner := (side_before + side_after).normalized()
		moved.append(points[index] + corner * (by / maxf(corner.dot(side_after), 0.2)))
	return moved
