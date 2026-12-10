extends SceneTree
## Bends a level's course into a winding river and moves everything along with it:
##   godot --headless --path . --script res://tools/curve_level.gd -- greybox_01
## Obstacles, pickups and gates keep their distance along the course and across it. The banks
## become collision only; the scenery draws them. Run add_coins and dress_level afterwards.

const SPACING := 8.0
## How far the river swings either side. The camera never turns, so bends stay near 30 degrees.
const SWING := 13.0
const WIDTH := 20.0
const THICK := 2.0
const BANK_HEIGHT := 4.0


func _initialize() -> void:
	var path := "res://scenes/levels/level_%s.tscn" % OS.get_cmdline_user_args()[0]
	var level := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as LevelRoot
	var old := PackedVector2Array()
	for waypoint in level.waypoints:
		old.append(Vector2(waypoint.position.x, waypoint.position.z))
	var line := _curve(_length(old))

	var nodes: Array[Node3D] = []
	for holder: String in ["Hazards", "Pickups", "Spawners", "Markers"]:
		for node: Node in level.get_node(holder).get_children():
			nodes.append(node as Node3D)
	for node in nodes:
		var kept := _measure(old, Vector2(node.position.x, node.position.z))
		var spot := _along(line, kept.x)
		var at: Vector2 = spot[0] + Vector2(-spot[1].y, spot[1].x) * kept.y
		node.position = Vector3(at.x, node.position.y, at.y)
		if node.get_parent().name == "Markers":
			node.rotation.y = atan2(-spot[1].x, -spot[1].y)

	_waypoints(level, line)
	_banks(level, line)
	var low := line[0]
	var high := line[0]
	for point in line:
		low = low.min(point)
		high = high.max(point)
	var margin := Vector2.ONE * (WIDTH / 2.0 + THICK)
	level.play_bounds = AABB(Vector3(low.x - margin.x, -2.0, low.y - margin.y),
		Vector3(high.x - low.x + margin.x * 2.0, 4.0, high.y - low.y + margin.y * 2.0))
	level.collect()
	var packed := PackedScene.new()
	var ok := packed.pack(level) == OK and ResourceSaver.save(packed, path) == OK
	print("saved %s, %d waypoints, %.0f m" % [ok, line.size(), _length(line)])
	level.free()
	quit()


## The middle of the river: straight at the start and finish, swinging in between.
func _curve(length: float) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(0, 10)])
	var last := line[0]
	var travelled := 0.0
	var since := 0.0
	var down := -10.0
	while travelled < length:
		down += 0.5
		var wide := SWING * smoothstep(30.0, 110.0, down) * (1.0 - smoothstep(length - 130.0, length - 60.0, down))
		var at := Vector2(wide * (sin(TAU * (down - 30.0) / 190.0) + 0.2 * sin(TAU * down / 83.0)), -down)
		travelled += last.distance_to(at)
		since += last.distance_to(at)
		last = at
		if since >= SPACING or travelled >= length:
			line.append(at)
			since = 0.0
	return line


func _waypoints(level: LevelRoot, line: PackedVector2Array) -> void:
	var holder := level.get_node(^"Waypoints")
	for old in holder.get_children():
		holder.remove_child(old)
		old.free()
	for index in line.size():
		var waypoint := Marker3D.new()
		waypoint.name = "W%d" % index
		holder.add_child(waypoint)
		waypoint.owner = level
		waypoint.position = Vector3(line[index].x, 0.0, line[index].y)


func _banks(level: LevelRoot, line: PackedVector2Array) -> void:
	var banks := level.get_node(^"Course/Banks")
	for old in banks.get_children():
		banks.remove_child(old)
		old.free()
	var sides: Array[PackedVector2Array] = []
	for sign_: float in [1.0, -1.0]:
		var moved := PackedVector2Array()
		for index in line.size():
			var heading := (line[mini(index + 1, line.size() - 1)] - line[maxi(index - 1, 0)]).normalized()
			moved.append(line[index] + Vector2(heading.y, -heading.x) * sign_ * (WIDTH + THICK) / 2.0)
		sides.append(moved)
		for index in line.size() - 1:
			_wall(level, banks, "%s%d" % ["Left" if sign_ > 0.0 else "Right", index], moved[index], moved[index + 1])
	_wall(level, banks, "Back", sides[0][0], sides[1][0])
	_wall(level, banks, "Far", sides[0][-1], sides[1][-1])


func _wall(level: LevelRoot, banks: Node, title: String, from: Vector2, to: Vector2) -> void:
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# a little long, so neighbours overlap and the raft finds no gap
	box.size = Vector3(THICK, BANK_HEIGHT, from.distance_to(to) + 0.4)
	holder.shape = box
	holder.name = title
	banks.add_child(holder)
	holder.owner = level
	var middle := (from + to) / 2.0
	holder.position = Vector3(middle.x, 1.0, middle.y)
	holder.rotation.y = atan2(-(to.x - from.x), -(to.y - from.y))


## x is metres along the line to the nearest point, y how far across, to one side or the other.
func _measure(line: PackedVector2Array, at: Vector2) -> Vector2:
	var best := INF
	var result := Vector2.ZERO
	var run := 0.0
	for index in line.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(at, line[index], line[index + 1])
		if at.distance_to(near) < best:
			best = at.distance_to(near)
			var heading := (line[index + 1] - line[index]).normalized()
			result = Vector2(run + line[index].distance_to(near), (at - near).dot(Vector2(-heading.y, heading.x)))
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


func _length(line: PackedVector2Array) -> float:
	var total := 0.0
	for index in line.size() - 1:
		total += line[index].distance_to(line[index + 1])
	return total
