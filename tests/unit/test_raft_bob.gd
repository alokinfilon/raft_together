extends "res://tests/test_case.gd"
## The raft's floating looks: it keeps moving when still, and answers to speed and the rider.


func _run(bob: RaftBob, seconds: float, moving: Vector2, rider_angle: float) -> void:
	for frame in int(seconds * 60.0):
		bob.step(1.0 / 60.0, moving, rider_angle)


func test_a_still_raft_still_moves_on_the_water() -> void:
	var bob := RaftBob.new()
	var lowest := 0.0
	var highest := 0.0
	for frame in 600:
		bob.step(1.0 / 60.0, Vector2.ZERO, 0.0)
		lowest = minf(lowest, bob.position.y)
		highest = maxf(highest, bob.position.y)
	check(highest - lowest > 0.1, "rises and falls: %s" % (highest - lowest))
	bob.free()


func test_the_front_lifts_with_speed_and_the_rider_side_dips() -> void:
	var bob := RaftBob.new()
	# forward is -y, and a rider at angle 0 is at the back
	_run(bob, 4.0, Vector2(0.0, -9.0), 0.0)
	check(bob.lean.y < -deg_to_rad(5.0), "front up, back down: %s" % bob.lean)
	bob.free()


func test_one_long_frame_does_not_throw_it_over() -> void:
	var bob := RaftBob.new()
	bob.step(1.0, Vector2(12.0, -12.0), 1.0)
	check(bob.lean.is_finite() and bob.lean.length() < deg_to_rad(20.0), "%s" % bob.lean)
	bob.free()
