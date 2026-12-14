extends SceneTree
## Lays out a level as a winding river, keeping its scene file:
##   godot --headless --path . --script res://tools/make_level.gd -- greybox_02
## then add_rollers, add_coins, dress_level (with a window), and finally
##   godot --headless --path . --script res://tools/make_level.gd -- greybox_02 attach
## which puts the scenery into the level. Laying out again empties its hazards and pickups.
## For level 1, whose course is not laid out here, "greybox_01 refit" instead brings its banks,
## gates and whirlpools to the river's width and replaces its pendulums and floating balls.

const Builder := preload("levels/level_builder.gd")
const WHIRLPOOL := "res://scenes/hazards/hazard_whirlpool.tscn"
const RING := "res://scenes/hazards/hazard_spinner_ring.tscn"
const SWING := "res://scenes/hazards/hazard_swing.tscn"
const SWING_BALL := "res://scenes/hazards/hazard_swing_ball.tscn"
const FLOAT_BALL := "res://scenes/hazards/hazard_float_ball.tscn"
const WIDTH := 18.0
## How far from the middle of the river whirlpools lie.
const WHIRLPOOL_AT := 5.4
const SPACING := 8.0
## swing and wave shape the bends; the camera never turns, so they stay near 30 degrees.
const PLANS := {
	# level 1 was bent from a straight course, so only its traps are planned here
	"greybox_01": {"swings": [[130.0, 7.5, 0.34, SWING], [500.0, 7.0, 0.64, SWING_BALL],
			[720.0, 7.5, 0.6, SWING]],
		"balls": [[300.0, 4.3], [330.0, -4.3], [650.0, -4.3], [680.0, 4.3], [880.0, 4.3]]},
	"greybox_02": {"finish": 1050.0, "swing": -13.0, "wave": 170.0, "whirlpools": 3,
		"checkpoints": [210.0, 420.0, 630.0, 840.0],
		"swings": [[150.0, 7.5, 0.0, SWING], [480.0, 7.0, 0.3, SWING_BALL], [750.0, 7.5, 0.6, SWING]],
		"balls": [[300.0, -4.3], [330.0, 4.3], [690.0, 4.3], [720.0, 4.3], [950.0, -4.3]]},
	"greybox_03": {"finish": 1100.0, "swing": 14.0, "wave": 160.0, "whirlpools": 5,
		"checkpoints": [220.0, 440.0, 660.0, 880.0],
		"swings": [[190.0, 7.5, 0.34, SWING], [480.0, 7.0, 0.3, SWING_BALL], [700.0, 7.5, 0.94, SWING]],
		"balls": [[270.0, 4.3], [300.0, 4.3], [600.0, 4.3], [820.0, -4.3], [1040.0, -4.3]]},
	# a short course for trying the turning wheel: metres along, metres across, seconds a turn
	"demo_wheel": {"finish": 260.0, "swing": 6.0, "wave": 170.0, "whirlpools": 0,
		"checkpoints": [95.0, 175.0],
		"wheels": [[45.0, 5.0, 10.0], [75.0, -5.0, 7.0], [125.0, 4.2, 9.0], [155.0, -4.2, 5.0],
			[205.0, 4.0, 6.0], [230.0, 4.0, 6.0]]},
	# a short course with the two pendulums (metres along, seconds a swing, where it starts, which
	# trap) and spiked balls afloat (metres along, metres across)
	"demo_swing": {"finish": 260.0, "swing": 5.0, "wave": 170.0, "whirlpools": 0,
		"checkpoints": [95.0, 170.0],
		"swings": [[55.0, 7.5, 0.0, SWING], [135.0, 7.0, 0.47, SWING_BALL]],
		"balls": [[82.0, 4.2], [108.0, -4.2], [188.0, -4.2], [208.0, 4.2], [232.0, -4.2]]},
}


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var title: String = arguments[0]
	var path := "res://scenes/levels/level_%s.tscn" % title
	var level := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as LevelRoot
	if arguments.size() > 1 and arguments[1] == "refit":
		_refit(level, PLANS[title])
	elif arguments.size() > 1:
		_attach(level, title)
	else:
		_lay_out(level, PLANS[title])
	level.collect()
	var packed := PackedScene.new()
	var ok := packed.pack(level) == OK and ResourceSaver.save(packed, path) == OK
	print("saved %s, %s" % [ok, path])
	level.free()
	quit()


func _attach(level: LevelRoot, title: String) -> void:
	if level.has_node(^"Scenery"):
		return
	var scenery := (load("res://scenes/scenery/scenery_%s.scn" % title) as PackedScene).instantiate(
		PackedScene.GEN_EDIT_STATE_INSTANCE)
	scenery.name = "Scenery"
	level.add_child(scenery)
	scenery.owner = level


func _lay_out(level: LevelRoot, plan: Dictionary) -> void:
	var points := _curve(plan)
	var fresh := Builder.build(String(level.name), points, WIDTH, plan.checkpoints, plan.finish)
	# the scenery draws the banks; they only need to stop the raft
	for mesh in fresh.get_node(^"Course/Banks").get_children():
		if mesh is MeshInstance3D:
			fresh.get_node(^"Course/Banks").remove_child(mesh)
			mesh.free()
	for old in level.get_children():
		level.remove_child(old)
		old.free()
	for part in fresh.get_children():
		var owned := part.find_children("*", "Node", true, false)
		fresh.remove_child(part)
		level.add_child(part)
		part.owner = level
		for child in owned:
			child.owner = level
	level.play_bounds = fresh.play_bounds
	fresh.free()
	for name: String in ["Hazards", "Pickups", "Spawners"]:
		var holder := Node3D.new()
		holder.name = name
		level.add_child(holder)
		holder.owner = level

	var count: int = plan.whirlpools
	for index in count:
		var distance: float = plan.finish * (index + 0.7) / (count + 0.4)
		var pose: RaftPose = Builder._at(points, distance)
		var across := Vector3(cos(pose.yaw), 0.0, -sin(pose.yaw))
		var node := (load(WHIRLPOOL) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		node.name = "Whirlpool%d" % (index + 1)
		level.get_node(^"Hazards").add_child(node)
		node.owner = level
		node.position = pose.position + across * (WHIRLPOOL_AT if index % 2 == 0 else -WHIRLPOOL_AT)

	_place_traps(level, points, plan)


func _refit(level: LevelRoot, plan: Dictionary) -> void:
	var points := PackedVector2Array()
	for waypoint in level.waypoints:
		points.append(Vector2(waypoint.position.x, waypoint.position.z))

	var banks := level.get_node(^"Course/Banks")
	for old in banks.get_children():
		banks.remove_child(old)
		old.free()
	var out := WIDTH / 2.0 + Builder.BANK_THICKNESS / 2.0
	var left := Builder._offset(points, out)
	var right := Builder._offset(points, -out)
	var paint := StandardMaterial3D.new()
	for index in points.size() - 1:
		Builder._wall(level, banks, "Left%d" % index, left[index], left[index + 1], paint)
		Builder._wall(level, banks, "Right%d" % index, right[index], right[index + 1], paint)
	Builder._wall(level, banks, "Back", left[0], right[0], paint)
	Builder._wall(level, banks, "Far", left[-1], right[-1], paint)
	for mesh in banks.get_children():
		if mesh is MeshInstance3D:
			banks.remove_child(mesh)
			mesh.free()

	for gate: Node3D in level.checkpoints + [level.finish]:
		((gate.get_node(^"Shape") as CollisionShape3D).shape as BoxShape3D).size.x = WIDTH
		(gate.get_node(^"PostLeft") as Node3D).position.x = -WIDTH / 2.0 + 0.5
		(gate.get_node(^"PostRight") as Node3D).position.x = WIDTH / 2.0 - 0.5
		((gate.get_node(^"Bar") as MeshInstance3D).mesh as BoxMesh).size.x = WIDTH - 1.0

	for old in level.get_node(^"Hazards").get_children():
		if old.name.begins_with("Swing") or old.name.begins_with("Float"):
			old.get_parent().remove_child(old)
			old.free()
		elif String(old.name).contains("Whirlpool"):
			var node := old as Node3D
			var at := Vector2(node.position.x, node.position.z)
			var middle := points[0]
			for index in points.size() - 1:
				var near := Geometry2D.get_closest_point_to_segment(at, points[index], points[index + 1])
				if at.distance_to(near) < at.distance_to(middle):
					middle = near
			var spot := middle + (at - middle).limit_length(WHIRLPOOL_AT)
			node.position = Vector3(spot.x, node.position.y, spot.y)
	_place_traps(level, points, plan)


## Pendulums, floating balls and wheels, at the metres along the course the plan gives.
func _place_traps(level: LevelRoot, points: PackedVector2Array, plan: Dictionary) -> void:
	var swings: Array = plan.get("swings", [])
	for index in swings.size():
		var pose: RaftPose = Builder._at(points, swings[index][0])
		var node := (load(swings[index][3]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as SwingMoverComponent
		node.name = "Swing%d" % (index + 1)
		level.get_node(^"Hazards").add_child(node)
		node.owner = level
		node.position = pose.position
		node.rotation.y = pose.yaw
		node.period_seconds = swings[index][1]
		node.phase = swings[index][2]

	var balls: Array = plan.get("balls", [])
	for index in balls.size():
		var pose: RaftPose = Builder._at(points, balls[index][0])
		var across := Vector3(cos(pose.yaw), 0.0, -sin(pose.yaw))
		var node := (load(FLOAT_BALL) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
		node.name = "Float%d" % (index + 1)
		level.get_node(^"Hazards").add_child(node)
		node.owner = level
		node.position = pose.position + across * float(balls[index][1])

	var wheels: Array = plan.get("wheels", [])
	for index in wheels.size():
		var pose: RaftPose = Builder._at(points, wheels[index][0])
		var across := Vector3(cos(pose.yaw), 0.0, -sin(pose.yaw))
		var node := (load(RING) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as TurnMoverComponent
		node.name = "Spinner%d" % (index + 1)
		level.get_node(^"Hazards").add_child(node)
		node.owner = level
		node.position = pose.position + across * float(wheels[index][1])
		node.period_seconds = wheels[index][2]


## Straight at the start and finish, swinging in between.
func _curve(plan: Dictionary) -> PackedVector2Array:
	var finish: float = plan.finish
	var swing: float = plan.swing
	var wave: float = plan.wave
	var line := PackedVector2Array([Vector2(0, 10)])
	var last := line[0]
	var travelled := 0.0
	var since := 0.0
	var down := -10.0
	# the water ends a little past the finish
	while travelled < finish + 10.0:
		down += 0.5
		var wide := swing * smoothstep(30.0, 110.0, down) * (1.0 - smoothstep(finish - 120.0, finish - 50.0, down))
		var at := Vector2(wide * (sin(TAU * (down - 30.0) / wave) + 0.2 * sin(TAU * down / 83.0)), -down)
		travelled += last.distance_to(at)
		since += last.distance_to(at)
		last = at
		if since >= SPACING or travelled >= finish + 10.0:
			line.append(at)
			since = 0.0
	return line
