extends "res://tests/test_case.gd"
## The rider's walk round the tube is looks only: it follows the raft and never touches physics.

const RAFT := preload("res://scenes/rafts/raft_grey_box.tscn")


func _rider(raft: RigidBody3D) -> RiderMotion:
	return raft.get_node(^"Visual/BearRider") as RiderMotion


func _run(rider: RiderMotion, wanted: float) -> void:
	for step in 100:
		rider.step(0.02, wanted)


func test_the_rider_goes_where_the_motor_says_and_stays_in_the_water() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	var rider := _rider(raft)
	check(rider != null, "the bear has the motion script")
	for wanted: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		_run(rider, wanted)
		var at := Vector3(sin(wanted), 0.0, cos(wanted)) * rider.ring_radius + Vector3.UP * rider.ring_height
		check(rider.position.distance_to(at) < 0.01, "at %s: %s" % [wanted, rider.position])
	check(rider.position.y < -0.2 and rider.position.y + 1.5 > 0.3, "waist under, head above")
	check(rider.ring_radius > 1.95 and rider.ring_radius < 2.15, "against the tube, hands on it")
	equal(rider.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing for physics")
	raft.free()


func test_the_tube_sits_half_in_the_water() -> void:
	var raft := RAFT.instantiate() as RigidBody3D
	var tube := raft.get_node(^"Visual/RaftModel") as Node3D
	var low := tube.position.y - 0.09 * tube.scale.y
	var high := tube.position.y + 0.085 * tube.scale.y
	check(low < -0.1 and high > 0.3, "water line (0) cuts the tube: %s to %s" % [low, high])
	raft.free()
