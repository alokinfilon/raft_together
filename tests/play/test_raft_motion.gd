extends "res://tests/test_case.gd"
## The raft in the running game. Outcomes and tolerances only, never exact positions.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const ScriptedIntentSource := preload("res://tests/support/scripted_intent_source.gd")

const TICKS := 5


## Drives the same intent on every tick.
class Steady extends IIntentSource:
	var intent := RaftIntent.new()

	func sample(_tick: int) -> RaftIntent:
		return intent

	func reset() -> void:
		pass


func _start(source: IIntentSource, countdown: int = TICKS) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	use_fixtures(app, {&"countdown_seconds": countdown / 50.0})
	if source != null:
		dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return source)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


func _drive(source: IIntentSource) -> AppRoot:
	var app: AppRoot = await _start(source)
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.SUCCEEDED, "play")
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	return app


func _ticks(count: int) -> void:
	for index in count:
		await tree.physics_frame


func _motor(app: AppRoot) -> RaftMotor:
	return app.scenes.current_run.motor


func test_without_input_the_raft_stays_put() -> void:
	var app: AppRoot = await _drive(Steady.new())
	var before := _motor(app).pose()
	await _ticks(40)
	check(_motor(app).pose().position.distance_to(before.position) < 0.05, "no drift")


func test_thrust_drives_forward_and_stops_when_released() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	source.intent = RaftIntent.new(0.0, true)
	await _ticks(60)
	var moving := _motor(app).pose()
	check(moving.position.z < -2.0, "forward is -Z, at %s" % moving.position)
	check(absf(moving.position.x) < 0.2, "straight")
	check(_motor(app).granted_thrust, "granted")
	source.intent = RaftIntent.new()
	var speed := _motor(app).speed()
	await _ticks(60)
	var after := _motor(app).speed()
	check(after < speed * 0.75 and after > speed * 0.3, "it glides on and slows: %s of %s" % [after, speed])


func test_steer_moves_the_rider_and_the_raft_goes_the_opposite_way() -> void:
	for side: float in [1.0, -1.0]:
		var source := Steady.new()
		var app: AppRoot = await _drive(source)
		source.intent = RaftIntent.new(side)
		await _ticks(30)
		var motor := _motor(app)
		check(signf(motor.rider_angle) == side, "rider moved to side %s: %s" % [side, motor.rider_angle])
		check(motor.pose().position.length() < 0.05, "moving the rider alone does not move the raft")
		source.intent = RaftIntent.new()
		var stayed := motor.rider_angle
		await _ticks(20)
		equal(motor.rider_angle, stayed, "stays put without input")
		source.intent = RaftIntent.new(0.0, true)
		await _ticks(30)
		check(signf(motor.global_position.x) == -side, "pushed away: %s" % motor.global_position)
		check(absf(motor.global_rotation.y) < 0.01, "never turns")
		app.queue_free()
		await frames(2)


func test_the_raft_is_held_during_the_countdown_and_while_paused_in_it() -> void:
	var source := Steady.new()
	source.intent = RaftIntent.new(1.0, true)
	var app: AppRoot = await _start(source, 500)
	await app.flow.play_level_async(FLAT)
	var before := _motor(app).pose()
	var referee := app.scenes.current_run.referee
	var at_start := referee.countdown_left_seconds()
	await _ticks(30)
	check(referee.countdown_left_seconds() < at_start, "counting")
	app.hud.pause_button.pressed.emit()
	var left := referee.countdown_left_seconds()
	await _ticks(10)
	equal(referee.countdown_left_seconds(), left, "the countdown stops with the game")
	check(_motor(app).pose().position.distance_to(before.position) < 0.05, "held")


func test_g07_pause_freezes_the_raft_and_resume_continues() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	source.intent = RaftIntent.new(0.4, true)
	await _ticks(30)
	app.hud.pause_button.pressed.emit()
	await _ticks(2)
	var frozen := _motor(app).pose()
	var tick := app.scenes.current_run.ticker.tick
	await _ticks(80)
	check(_motor(app).pose().position.distance_to(frozen.position) < 0.01, "same place")
	equal(app.scenes.current_run.ticker.tick, tick, "same tick")
	app.pause_view.resume_button.pressed.emit()
	await _ticks(2)
	var after := _motor(app).pose()
	var step := after.position.distance_to(frozen.position)
	check(step > 0.01 and step < 1.0, "continues without a jump: %s" % step)
	check(after.velocity.distance_to(frozen.velocity) < 2.0, "same motion")


func test_g13_a_one_frame_tap_thrusts_on_the_next_tick() -> void:
	var app: AppRoot = await _drive(null)
	await tree.physics_frame
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"run_thrust"
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	var ticker := app.scenes.current_run.ticker
	var tapped_at := ticker.tick
	var granted: Array[int] = []
	for index in 6:
		await tree.physics_frame
		if _motor(app).granted_thrust and not ticker.tick in granted:
			granted.append(ticker.tick)
	equal(granted, [tapped_at + 1] as Array[int], "exactly the next tick")
	check(_motor(app).speed() > 0.0, "the raft moved")


func test_retry_while_thrusting_returns_to_the_start() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	source.intent = RaftIntent.new(1.0, true)
	await _ticks(40)
	var old := _motor(app)
	source.intent = RaftIntent.new()
	app.hud.pause_button.pressed.emit()
	app.pause_view.retry_button.pressed.emit()
	await until(func() -> bool: return app.flow.state == AppState.Value.IN_RUN, "retry")
	await _ticks(3)
	check(not is_instance_valid(old), "old raft destroyed")
	var pose := _motor(app).pose()
	check(pose.position.length() < 0.05 and pose.velocity.length() < 0.05 and absf(pose.yaw) < 0.01, "at the start")
	var slot := app.world.get_node(^"Play/LevelSlot")
	equal(slot.get_child_count(), 2, "one level and one raft")


func test_the_banks_hold_the_raft_in() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	_motor(app).teleport(RaftPose.new(Vector3(8, 0, -30), -PI / 2.0, Vector3(12, 0, 0)))
	source.intent = RaftIntent.new(1.0, true)
	var furthest := 0.0
	for index in 100:
		await tree.physics_frame
		var at := _motor(app).global_position
		furthest = maxf(furthest, absf(at.x))
		check(absf(at.y) < 0.01, "stays on the water")
	check(furthest < 12.0, "never inside the bank: %s" % furthest)


func test_a_raft_outside_the_world_is_returned() -> void:
	var app: AppRoot = await _drive(Steady.new())
	expected_errors = 1
	_motor(app).teleport(RaftPose.new(Vector3(0, 0, 500)))
	await _ticks(4)
	check(_motor(app).global_position.length() < 0.05, "back at the start")


func test_the_camera_follows_and_lets_go() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	var camera := app.world.get_node(^"Play/PlayCamera") as FollowCamera
	var before := camera.global_position
	source.intent = RaftIntent.new(0.0, true)
	await _ticks(60)
	await frames(2)
	check(camera.global_position.z < before.z - 1.0, "followed")
	app.scenes.current_run.dispose()
	check(not camera.is_bound(), "released")


func test_a_bad_raft_gives_a_message_instead_of_a_run() -> void:
	var app: AppRoot = await _start(Steady.new())
	app.scenes.catalogue.level(FLAT).raft.mass = 0.0
	expected_errors = 2  # the compose and the load each log it
	equal(await app.flow.play_level_async(FLAT), OpStatus.Value.FAILED, "refused")
	equal(app.prompts.showing(), AppFlow.LOAD_FAILED_KEY, "message")


func test_a_run_does_not_change_the_definition() -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	var raft := app.scenes.catalogue.level(FLAT).raft
	var before := [raft.mass, raft.thrust_force, raft.drag, raft.max_speed]
	source.intent = RaftIntent.new(1.0, true)
	await _ticks(20)
	equal([raft.mass, raft.thrust_force, raft.drag, raft.max_speed], before, "unchanged")
