extends "res://tests/test_case.gd"
## The scenery's rules, on the plan: it repeats, stays out of the water and off the gates,
## and the saved scenery holds nothing that could touch gameplay.

const Builder := preload("res://tools/levels/scenery_builder.gd")
const LEVEL := "res://scenes/levels/level_greybox_01.tscn"
const SCENERY := "res://scenes/scenery/scenery_greybox_01.scn"


func _level() -> LevelRoot:
	return (load(LEVEL) as PackedScene).instantiate() as LevelRoot


func test_the_same_seed_gives_the_same_scenery() -> void:
	var level := _level()
	var first: Array[Dictionary] = Builder.plan(level, 7)
	check(first.size() > 100, "something was placed: %d" % first.size())
	equal(Builder.plan(level, 7), first, "same seed")
	check(Builder.plan(level, 8) != first, "another seed differs")
	level.free()


func test_nothing_stands_in_the_water_or_across_a_gate() -> void:
	var level := _level()
	var line := PackedVector2Array()
	for waypoint in level.waypoints:
		line.append(Vector2(waypoint.position.x, waypoint.position.z))
	for item: Dictionary in Builder.plan(level, 7):
		var at := Vector2((item.at as Vector3).x, (item.at as Vector3).z)
		var base: float = Builder.MODELS[item.model].base * float(item.scale)
		# reeds, lily pads and boulders dress the water's edge itself
		var margin: bool = item.model == "reeds" or str(item.model).begins_with("lily") or str(item.model).begins_with("rock")
		var least := -2.0 if margin else minf(base, 0.3) - 0.001
		check(Builder.edge_distance(line, at) >= least, "%s in the water at %s" % [item.model, at])
		check(at.distance_to(Vector2(level.finish.position.x, level.finish.position.z)) > 9.0,
			"%s on the finish at %s" % [item.model, at])
	level.free()


func test_the_level_shows_its_scenery_and_it_is_looks_only() -> void:
	var level := _level()
	check(level.get_node_or_null(^"Scenery") != null, "the level has its scenery")
	level.free()
	var scenery := (load(SCENERY) as PackedScene).instantiate() as Node3D
	check(scenery.get_child_count() > 0, "baked")
	equal(scenery.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing for physics")
	for node in scenery.find_children("*", "Node", true, false):
		check(node.get_script() == null, "%s has no script" % node.name)
	scenery.free()


func test_the_bridge_crosses_over_the_camera() -> void:
	var scenery := (load(SCENERY) as PackedScene).instantiate() as Node3D
	var bridge := scenery.get_node_or_null(^"Bridge") as MeshInstance3D
	check(bridge != null, "the level has its bridge")
	if bridge != null:
		var lowest := INF
		for point: Vector3 in bridge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			# x runs across the water
			if absf(point.x) < Builder.HALF_WIDTH - 1.5:
				lowest = minf(lowest, point.y)
		check(lowest > 7.0, "clear water under it: %s" % lowest)
	scenery.free()


func test_both_banks_are_filled_all_the_way() -> void:
	var level := _level()
	var counts := {}
	for item: Dictionary in Builder.plan(level, 7):
		var file: String = Builder.MODELS[item.model].file
		if Builder.SCATTERED.slice(1).any(func(start: String) -> bool: return file.begins_with(start)):
			continue
		var at := Vector2((item.at as Vector3).x, (item.at as Vector3).z)
		# which bank of the nearest leg, and how far down the course
		var best := INF
		var key := Vector2i.ZERO
		var travelled := 0.0
		for index in level.waypoints.size() - 1:
			var from := Vector2(level.waypoints[index].position.x, level.waypoints[index].position.z)
			var to := Vector2(level.waypoints[index + 1].position.x, level.waypoints[index + 1].position.z)
			var near := Geometry2D.get_closest_point_to_segment(at, from, to)
			if at.distance_to(near) < best:
				best = at.distance_to(near)
				key = Vector2i(floori((travelled + from.distance_to(near)) / 100.0),
					1 if (to - from).cross(at - from) > 0.0 else 0)
			travelled += from.distance_to(to)
		counts[key] = int(counts.get(key, 0)) + 1
	for stretch in 10:
		var one := int(counts.get(Vector2i(stretch, 0), 0))
		var other := int(counts.get(Vector2i(stretch, 1), 0))
		check(mini(one, other) >= maxi(one, other) * 0.6, "uneven at %d00 m: %d and %d" % [stretch, one, other])
	level.free()
