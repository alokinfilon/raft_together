extends "res://tests/test_case.gd"
## The rider's walk round the tube is looks only: it follows the raft and never touches physics.

const RAFT := preload("res://scenes/rafts/raft_grey_box.tscn")


func _rider(raft: RigidBody3D) -> RiderMotion:
	return raft.get_node(^"Visual/BearRider") as RiderMotion


func _run(rider: RiderMotion, seconds: float, turning: float, pushing: bool) -> void:
	for step in int(seconds * 50.0):
		rider.step(0.02, turning, pushing)


func _on_ring(rider: RiderMotion) -> bool:
	return absf(Vector2(rider.position.x, rider.position.z).length() - rider.ring_radius) < 0.01


func test_the_bear_rides_the_tube_with_the_motion_script() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	check(_rider(raft) != null, "the bear has the motion script")
	raft.free()


func test_pushing_sends_the_bear_to_the_back() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	var rider := _rider(raft)
	_run(rider, 3.0, 0.0, true)
	check(rider.position.z > rider.ring_radius - 0.05 and absf(rider.position.x) < 0.05, "at the back: %s" % rider.position)
	check(_on_ring(rider), "on the ring")
	raft.free()


func test_turning_sends_the_bear_to_that_side() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	var rider := _rider(raft)
	_run(rider, 3.0, 1.0, false)
	check(rider.position.x < -rider.ring_radius + 0.05, "left turn, bear on the left: %s" % rider.position)
	_run(rider, 4.0, -1.0, false)
	check(rider.position.x > rider.ring_radius - 0.05, "right turn, bear on the right: %s" % rider.position)
	check(_on_ring(rider), "on the ring")
	raft.free()


func test_the_bear_never_leaves_the_ring_and_strolls_when_idle() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	var rider := _rider(raft)
	var start := rider.angle
	for step in 400:
		rider.step(0.02, 0.0, false)
		check(_on_ring(rider), "on the ring at every step")
	check(absf(wrapf(rider.angle - start, -PI, PI)) > 0.3, "strolled round the tube")
	raft.free()


func test_the_walk_bobs_and_the_bear_has_no_collider() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	var rider := _rider(raft)
	var highest := 0.0
	for step in 100:
		rider.step(0.02, 1.0, false)
		highest = maxf(highest, rider.position.y - rider.ring_height)
	check(highest > 0.03, "hops while walking: %s" % highest)
	equal(rider.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing for physics")
	raft.free()
