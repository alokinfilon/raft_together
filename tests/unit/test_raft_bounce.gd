extends "res://tests/test_case.gd"
## A hit comes back off what it struck, and a hard one along it turns the raft.


func _motor(moving: Vector3) -> RaftMotor:
	var motor := RaftMotor.new()
	motor._before = moving
	return motor


func test_a_hit_is_reflected_and_a_glancing_one_turns_the_raft() -> void:
	# a wall on the right, facing left
	var motor := _motor(Vector3(5.0, 0.0, -5.0))
	var after := motor.bounce(Vector3.LEFT, Vector3(0.0, 0.0, -5.0))
	check(is_equal_approx(after.x, -5.0 * RaftMotor.BOUNCE), "comes back out: %s" % after)
	check(is_equal_approx(after.z, -5.0), "keeps going along: %s" % after)
	check(absf(motor.spin) >= RaftMotor.MIN_SPIN and absf(motor.spin) <= RaftMotor.MAX_SPIN, "turns: %s" % motor.spin)
	equal(motor.bounce(Vector3.LEFT, after), after, "one hit counts once")
	motor.free()


func test_a_touch_does_nothing() -> void:
	var motor := _motor(Vector3(1.0, 0.0, -5.0))
	equal(motor.bounce(Vector3.LEFT, Vector3(0.0, 0.0, -5.0)), Vector3(0.0, 0.0, -5.0), "no bounce")
	equal(motor.spin, 0.0, "no turn")
	motor.free()
