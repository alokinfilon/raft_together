extends "res://tests/test_case.gd"
## G-12, the order of a tick, and the raft under stress. Outcomes and tolerances only.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")
const RAFT := preload("res://data/rafts/raft_basic_01.tres")
const PhysicsRules := preload("res://tools/checks/physics_rules.gd")

const TICK := 0.02


class Steady extends IIntentSource:
	var intent := RaftIntent.new()

	func sample(_tick: int) -> RaftIntent:
		return intent

	func reset() -> void:
		pass


## A finish gate that notes when it was touched, then reports as any contact component would.
class Probe extends Area3D:
	var ticker: RunTicker
	var sink: IContactSink
	## Pairs of tick and post steps done, one per report.
	var seen: Array = []

	func _init(depth: float) -> void:
		collision_layer = PhysicsLayers.RUN_TRIGGER
		collision_mask = PhysicsLayers.MASKS[PhysicsLayers.RUN_TRIGGER]
		var holder := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(8, 2, depth)
		holder.shape = box
		add_child(holder)
		body_entered.connect(_entered)

	func _entered(_body: Node3D) -> void:
		seen.append([ticker.tick, ticker.stepped_tick])
		sink.report(ContactReport.new(ContactKind.Value.FINISH, 1))


## Moves the probe onto a resting raft in the pre step of one known tick.
class Pounce extends IRunMover:
	var probe: Probe
	var at_tick: int

	func pose(run_time: float) -> void:
		if roundi(run_time / TICK) == at_tick:
			probe.global_position = Vector3.ZERO


var _log: RecordingLog


func _drive(source: IIntentSource) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	_log = RecordingLog.new()
	var log := _log
	dev.wrap(&"log", func(_real: ILog) -> ILog: return log)
	dev.wrap(&"tuning", func(tuning: TuningProfile) -> TuningProfile:
		var copy := tuning.duplicate() as TuningProfile
		copy.countdown_seconds = 0.1
		return copy)
	dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return source)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	await app.flow.play_level_async("level.test.flat")
	await until(func() -> bool: return app.scenes.current_run.phase == RunPhase.Value.ACTIVE, "active")
	return app


func _ticks(count: int) -> void:
	for index in count:
		await tree.physics_frame


func _place(app: AppRoot, probe: Probe, at: Vector3) -> void:
	probe.ticker = app.scenes.current_run.ticker
	probe.sink = app.scenes.current_run.contacts
	probe.position = at
	app.scenes.current_run.motor.get_parent().add_child(probe)


## One report, made before the post step of its tick, and judged by that post step.
func _check_order(app: AppRoot, probe: Probe, what: String) -> void:
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.WON, what + ": won")
	await _ticks(3)
	equal(probe.seen.size(), 1, what + ": one report")
	if probe.seen.size() != 1:
		return
	var reported: int = probe.seen[0][0]
	equal(probe.seen[0][1], reported - 1, what + ": before its post step")
	equal(run.ticker.stepped_tick, reported, what + ": judged by it")
	equal(run.ticker.tick, reported, what + ": no tick after the finish")


func _drive_into_a_gate(what: String) -> void:
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	var probe := Probe.new(0.5)
	_place(app, probe, Vector3(0, 0, -6))
	source.intent = RaftIntent.new(0.0, true)
	await _check_order(app, probe, what)


func test_g12_a_raft_driving_into_a_trigger() -> void:
	await _drive_into_a_gate("driving")


func test_g12_with_two_ticks_to_a_frame() -> void:
	var cap := Engine.max_fps
	var source := Steady.new()
	var app: AppRoot = await _drive(source)
	Engine.max_fps = 25
	var probe := Probe.new(0.5)
	_place(app, probe, Vector3(0, 0, -6))
	source.intent = RaftIntent.new(0.0, true)
	await _check_order(app, probe, "low frame rate")
	Engine.max_fps = cap


func test_g12_a_mover_entering_a_resting_raft_is_reported_in_its_own_tick() -> void:
	var app: AppRoot = await _drive(Steady.new())
	var probe := Probe.new(0.5)
	_place(app, probe, Vector3(0, 0, -60))
	var mover := Pounce.new()
	mover.probe = probe
	mover.at_tick = app.scenes.current_run.ticker.tick + 10
	app.scenes.current_run.ticker.add_mover(mover)
	await _check_order(app, probe, "mover")
	equal(probe.seen[0][0] if not probe.seen.is_empty() else -1, mover.at_tick, "the tick it moved in")


func test_g12_pausing_around_the_entry_still_gives_one_report() -> void:
	var app: AppRoot = await _drive(Steady.new())
	var probe := Probe.new(0.5)
	_place(app, probe, Vector3(0, 0, -60))
	var ticker := app.scenes.current_run.ticker
	var mover := Pounce.new()
	mover.probe = probe
	mover.at_tick = ticker.tick + 10
	ticker.add_mover(mover)
	await until(func() -> bool: return ticker.tick >= mover.at_tick, "the entry tick")
	var hold := app.pause.acquire(PauseReason.Value.DEV_TOOL)
	await _ticks(20)
	check(probe.seen.size() <= 1, "never twice while paused")
	hold.dispose()
	await _check_order(app, probe, "pause")


func test_a_frame_hitch_is_logged_once_and_not_repaid() -> void:
	var app: AppRoot = await _drive(Steady.new())
	await _ticks(10)
	var before := app.scenes.current_run.ticker.tick
	var lines := _log.lines.size()
	await tree.process_frame
	OS.delay_msec(300)
	await tree.process_frame
	await tree.process_frame
	var ran := app.scenes.current_run.ticker.tick - before
	check(ran <= 9, "no burst for the lost 0.3 s: %d ticks" % ran)
	var warned := 0
	for index in range(lines, _log.lines.size()):
		if _log.lines[index].begins_with("Frame hitch"):
			warned += 1
	equal(warned, 1, "one warning")
	equal(app.scenes.current_run.phase, RunPhase.Value.ACTIVE, "carries on")


func test_a_broken_pose_ends_in_one_report() -> void:
	for broken: RaftPose in [RaftPose.new(Vector3(0, 0, 500)), RaftPose.new(Vector3.ZERO, 0.0, Vector3(NAN, 0, 0))]:
		var app: AppRoot = await _drive(Steady.new())
		var run := app.scenes.current_run
		run.motor.teleport(broken)
		await _ticks(10)
		equal(run.referee.hit_count, 1, "counted once, as out of bounds")
		check(run.motor.global_position.length() < 0.05 and run.motor.linear_velocity.is_finite(), "home again")
		app.queue_free()
		await frames(2)


# --- the raft on its own, many at a time -----------------------------------------------

func _world() -> Node3D:
	var world := Node3D.new()
	spawned.append(world)
	tree.root.add_child(world)
	return world


func _raft(world: Node3D, at: Vector3, definition: RaftDefinition = RAFT, yaw: float = 0.0) -> RaftMotor:
	var motor := definition.prefab.instantiate() as RaftMotor
	world.add_child(motor)
	motor.construct(definition, RaftPose.new(at, yaw), RecordingLog.new())
	return motor


func _wall(world: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PhysicsLayers.ENVIRONMENT
	body.collision_mask = 0
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	holder.shape = box
	body.add_child(holder)
	body.position = at
	world.add_child(body)


func test_extreme_thrust_never_passes_the_cap() -> void:
	var definition := RAFT.duplicate() as RaftDefinition
	definition.thrust_force = 100000.0
	var motor := _raft(_world(), Vector3.ZERO, definition)
	var fastest := 0.0
	await tree.physics_frame  # from here each apply has exactly one step after it
	for index in 50:
		motor.apply(RaftIntent.new(0.0, true))
		await tree.physics_frame
		fastest = maxf(fastest, motor.speed())
	check(fastest <= definition.max_speed + 0.05, "fastest %s" % fastest)
	check(fastest > definition.max_speed - 0.5, "and it does reach it")
	motor.apply(RaftIntent.new())
	motor.linear_velocity = Vector3(0, 0, -500)
	motor.apply(RaftIntent.new())
	await _ticks(2)
	check(motor.speed() <= definition.max_speed + 0.05, "an outside push too: %s" % motor.speed())


func test_a_hundred_passes_at_one_and_a_half_times_the_cap_miss_no_trigger() -> void:
	var world := _world()
	var speed := RAFT.max_speed * 1.5
	var depth := PhysicsRules.minimum_depth(RAFT.max_speed, TICK)
	var touched := {}
	for index in 100:
		var x := index * 10.0
		var gate := Probe.new(depth)
		gate.body_entered.disconnect(gate._entered)
		(gate.get_child(0).shape as BoxShape3D).size.x = 4.0
		gate.position = Vector3(x, 0, -6)
		gate.body_entered.connect(func(_body: Node3D) -> void: touched[index] = true)
		world.add_child(gate)
		# started at a different point within one tick of travel each time
		var motor := _raft(world, Vector3(x, 0, index * speed * TICK / 100.0))
		motor.linear_velocity = Vector3(0, 0, -speed)
	await _ticks(60)
	equal(touched.size(), 100, "every pass seen")


func test_walls_hold_at_the_cap_head_on_and_at_a_shallow_angle() -> void:
	var world := _world()
	_wall(world, Vector3(0, 1, -10), Vector3(400, 3, 1))
	var rafts: Array[RaftMotor] = []
	for index in 6:
		var yaw := 0.0 if index < 3 else -deg_to_rad(75.0)
		var motor := _raft(world, Vector3(index * 12.0 - 30.0, 0, 0), RAFT, yaw)
		# not applied: nothing but the wall may stop them
		motor.linear_velocity = -motor.global_transform.basis.z * RAFT.max_speed * (1.0 + 0.25 * (index % 3))
		rafts.append(motor)
	var nearest: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for tick in 150:
		await tree.physics_frame
		for index in rafts.size():
			nearest[index] = minf(nearest[index], rafts[index].global_position.z)
	for index in rafts.size():
		check(nearest[index] < -6.0, "raft %d reached the wall: %s" % [index, nearest[index]])
		check(nearest[index] > -9.5, "raft %d stayed out of it: %s" % [index, nearest[index]])


func test_ten_seconds_pressed_into_a_wall() -> void:
	var world := _world()
	_wall(world, Vector3(0, 1, -5), Vector3(40, 3, 1))
	var motor := _raft(world, Vector3.ZERO)
	var furthest := 0.0
	for tick in 500:
		motor.apply(RaftIntent.new(0.0, true))
		await tree.physics_frame
		furthest = minf(furthest, motor.global_position.z)
	check(furthest > -3.0, "did not sink into the wall: %s" % furthest)
	check(absf(motor.global_position.y) < 0.01, "did not climb")
	check(motor.speed() < 0.5, "resting against it: %s" % motor.speed())


func test_height_and_tilt_survive_random_input() -> void:
	var world := _world()
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	_wall(world, Vector3(0, 1, -12), Vector3(200, 3, 1))
	var rafts: Array[RaftMotor] = []
	for index in 12:
		rafts.append(_raft(world, Vector3(index * 3.0 - 16.5, 0, 0)))
	var intents: Array[RaftIntent] = []
	intents.resize(rafts.size())
	for tick in 250:
		for index in rafts.size():
			if tick % 25 == 0:
				intents[index] = RaftIntent.new(dice.randf_range(-1.0, 1.0), dice.randf() < 0.8)
			rafts[index].apply(intents[index])
		await tree.physics_frame
	for motor in rafts:
		check(motor.global_position.z > -12.0, "kept by the wall")
		check(absf(motor.global_position.y) < 0.01, "height %s" % motor.global_position.y)
		check(absf(motor.global_rotation.x) < 0.01 and absf(motor.global_rotation.z) < 0.01, "tilt")


func test_the_looks_change_nothing_about_the_motion() -> void:
	var world := _world()
	var with_looks := _raft(world, Vector3.ZERO)
	var without := _raft(world, Vector3(10, 0, 0))
	without.get_node(^"Visual").queue_free()
	for tick in 60:
		for motor: RaftMotor in [with_looks, without]:
			motor.apply(RaftIntent.new(0.3, true))
		await tree.physics_frame
	var a := with_looks.global_position
	check(a.z < -2.0, "it did drive")
	var b := without.global_position - Vector3(10, 0, 0)
	check(a.distance_to(b) < 0.01, "%s and %s" % [a, b])
