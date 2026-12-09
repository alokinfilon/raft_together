extends "res://tests/test_case.gd"
## The rider's lean is looks only: it follows the raft and never touches physics.

const RAFT := preload("res://scenes/rafts/raft_grey_box.tscn")


func _rider(raft: RigidBody3D) -> RiderMotion:
	return raft.get_node(^"Visual/BearRider") as RiderMotion


func test_the_bear_rides_the_raft_with_the_motion_script() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	check(_rider(raft) != null, "the bear has the motion script")
	raft.free()


func test_the_rider_leans_into_a_turn_and_has_no_collider() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	tree.root.add_child(raft)
	var rider := _rider(raft)
	raft.angular_velocity = Vector3(0, 1.5, 0)
	for step in 60:
		rider._process(0.05)
	check(rider.rotation.z > deg_to_rad(10.0), "leaned left: %s" % rider.rotation.z)
	raft.angular_velocity = Vector3.ZERO
	for step in 120:
		rider._process(0.05)
	check(absf(rider.rotation.z) < deg_to_rad(1.0), "upright again")
	var colliders := rider.find_children("*", "CollisionObject3D", true, false)
	equal(colliders.size(), 0, "nothing for physics")
	raft.queue_free()
