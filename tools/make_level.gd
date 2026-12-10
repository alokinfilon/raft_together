extends SceneTree
## Lays out a level as a winding river, keeping its scene file:
##   godot --headless --path . --script res://tools/make_level.gd -- greybox_02
## then add_rollers, add_coins, dress_level (with a window), and finally
##   godot --headless --path . --script res://tools/make_level.gd -- greybox_02 attach
## which puts the scenery into the level. Laying out again empties its hazards and pickups.

const Builder := preload("levels/level_builder.gd")
const WHIRLPOOL := "res://scenes/hazards/hazard_whirlpool.tscn"
const WIDTH := 20.0
const SPACING := 8.0
## swing and wave shape the bends; the camera never turns, so they stay near 30 degrees.
const PLANS := {
	"greybox_02": {"finish": 1050.0, "swing": -13.0, "wave": 170.0, "whirlpools": 3,
		"checkpoints": [210.0, 420.0, 630.0, 840.0]},
	"greybox_03": {"finish": 1100.0, "swing": 14.0, "wave": 160.0, "whirlpools": 5,
		"checkpoints": [220.0, 440.0, 660.0, 880.0]},
}


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var title: String = arguments[0]
	var path := "res://scenes/levels/level_%s.tscn" % title
	var level := (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as LevelRoot
	if arguments.size() > 1:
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
		node.position = pose.position + across * (6.0 if index % 2 == 0 else -6.0)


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
