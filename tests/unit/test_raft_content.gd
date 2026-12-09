extends "res://tests/test_case.gd"
## The raft definition, and what the content scenes must contain.

const RAFT := "res://data/rafts/raft_basic_01.tres"
const LEVEL := "res://tests/fixtures/levels/test_flat.tscn"


func test_the_shipped_raft_is_usable() -> void:
	var raft := load(RAFT) as RaftDefinition
	equal(raft.problems(), PackedStringArray(), "no problems")


func test_bad_numbers_are_named() -> void:
	var raft := (load(RAFT) as RaftDefinition).duplicate() as RaftDefinition
	raft.mass = 0.0
	raft.thrust_force = -1.0
	raft.drag = NAN
	equal(raft.problems().size(), 3, str(raft.problems()))
	equal(RaftDefinition.new().problems().size(), 2, "no id and no prefab")


func test_raft_prefab_has_a_motor_a_hull_and_a_visual_without_physics() -> void:
	var instance := (load(RAFT) as RaftDefinition).prefab.instantiate()
	check(instance is RaftMotor, "motor on the root")
	check(instance.get_node_or_null(^"Hull") is CollisionShape3D, "hull")
	var visual := instance.get_node_or_null(^"Visual")
	check(visual != null and visual.get_child_count() > 0, "something to see")
	if visual != null:
		var has_mesh := false
		var stack: Array[Node] = visual.get_children()
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			check(not (node is CollisionObject3D) and not (node is CollisionShape3D) and (node.get_script() == null or node is RiderMotion),
				"%s is visual-only without physics or scripts (the rider's lean is looks only)" % node.name)
			if node is MeshInstance3D:
				has_mesh = true
			stack.append_array(node.get_children())
		check(has_mesh, "at least one mesh")
	instance.free()


func test_level_has_a_start() -> void:
	var instance := (load(LEVEL) as PackedScene).instantiate()
	check(instance.get_node_or_null(^"Start") is Marker3D, "start marker")
	instance.free()


func test_an_unconstructed_motor_does_nothing() -> void:
	var motor := RaftMotor.new()
	motor.apply(RaftIntent.new(1.0, true))
	check(not motor.is_constructed() and not motor.granted_thrust, "inert")
	motor.free()
