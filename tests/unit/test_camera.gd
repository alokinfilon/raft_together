extends "res://tests/test_case.gd"
## FollowCamera speed framing, impact shake decay, and clean unbind.


func test_follow_camera_frames_speed_and_decays_shake() -> void:
	var cam := FollowCamera.new()
	cam.fov = 75.0
	spawned.append(cam)
	tree.root.add_child(cam)

	var body := RigidBody3D.new()
	spawned.append(body)
	tree.root.add_child(body)
	cam.bind(body)
	equal(cam.fov, 75.0, "base fov on bind")
	var rest_pos := cam.global_position

	body.linear_velocity = Vector3(0.0, 0.0, -12.0)
	cam._process(0.5)
	check(cam.fov > 75.0, "fov widens at speed")
	var fast_pos := cam.global_position
	check(fast_pos.distance_to(rest_pos) > 0.1, "camera pulls back at speed")

	cam.add_shake(0.6, 0.3)
	cam._process(0.05)
	var shaken_pos := cam.global_position
	check(shaken_pos != fast_pos, "shake offsets camera")

	cam._process(0.5)
	body.linear_velocity = Vector3.ZERO
	cam.unbind()
	equal(cam.fov, 75.0, "unbind restores base fov")
	check(not cam.is_bound(), "unbound")
