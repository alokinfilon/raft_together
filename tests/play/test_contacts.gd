extends "res://tests/test_case.gd"
## Touches in the world reaching the rules. The raft is placed near a thing and the physics
## engine does the rest. Places are those of the obstacle fixture.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")
const PhysicsRules := preload("res://tools/checks/physics_rules.gd")


class Steady extends IIntentSource:
	var intent := RaftIntent.new()

	func sample(_tick: int) -> RaftIntent:
		return intent

	func reset() -> void:
		pass


func _play(level: String = OBSTACLE, changes: Dictionary = {}) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	var wanted := {&"countdown_seconds": 0.1, &"recovery_seconds": 0.4}
	wanted.merge(changes, true)
	use_fixtures(app, wanted)
	dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return Steady.new())
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	equal(await app.flow.play_level_async(level), OpStatus.Value.SUCCEEDED, "play")
	return app


func _active(app: AppRoot) -> RunScope:
	await _phase(app.scenes.current_run, RunPhase.Value.ACTIVE)
	return app.scenes.current_run


func _phase(run: RunScope, phase: RunPhase.Value) -> void:
	await until(func() -> bool: return run.phase == phase, RunPhase.Value.keys()[phase])


func _ticks(count: int) -> void:
	for index in count:
		await tree.physics_frame


func _put(run: RunScope, at: Vector3, velocity: Vector3 = Vector3.ZERO) -> void:
	run.motor.teleport(RaftPose.new(at, 0.0, velocity))


## Drives the raft into the rock from the near side.
func _into_the_rock(run: RunScope) -> void:
	_put(run, Vector3(6, 0, -12), Vector3(0, 0, -8))


func test_g04_one_hazard_costs_one_hit_and_the_run_comes_back() -> void:
	var app: AppRoot = await _play(OBSTACLE, {&"passive_regen_per_second": 0.0})
	var run: RunScope = await _active(app)
	var hits: Array = []
	run.bag.add(run.events.hazard_hit.subscribe(func(hit: HazardHitInfo) -> void: hits.append(hit.entity_id)))
	_into_the_rock(run)
	await _phase(run, RunPhase.Value.RECOVERING)
	await _phase(run, RunPhase.Value.ACTIVE)
	await _ticks(30)  # still against the rock after the recovery
	equal(hits, [run.level.hazards[0].entity_id], "one hit, from the rock")
	equal(run.energy.value, 90.0, "it cost energy")
	check(run.motor.global_position.z > -15.0, "the rock is solid: %s" % run.motor.global_position)
	equal(app.hud.tries_label.text, "hud.tries_left 2", "shown")


func test_g05_a_hazard_with_two_shapes_is_one_hit() -> void:
	var app: AppRoot = await _play(FLAT)
	var run: RunScope = await _active(app)
	var hazard := HazardComponent.new()
	hazard.definition = HazardDefinition.new()
	hazard.collision_layer = PhysicsLayers.HAZARD
	hazard.collision_mask = PhysicsLayers.MASKS[PhysicsLayers.HAZARD]
	for x: float in [-0.5, 0.5]:
		var holder := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2, 2, 2)
		holder.shape = box
		holder.position.x = x
		hazard.add_child(holder)
	hazard.position = Vector3(0, 0, -20)
	run.level.add_child(hazard)
	run.register(hazard)
	_put(run, Vector3(0, 0, -15), Vector3(0, 0, -10))
	await _ticks(60)
	equal(run.referee.hit_count, 1, "one")


func test_g06_a_thin_finish_is_seen_at_full_speed() -> void:
	var app: AppRoot = await _play(FLAT)
	var run: RunScope = await _active(app)
	var speed := app.scenes.catalogue.level(FLAT).raft.max_speed
	var finish := FinishZone.new()
	finish.collision_layer = PhysicsLayers.RUN_TRIGGER
	finish.collision_mask = PhysicsLayers.MASKS[PhysicsLayers.RUN_TRIGGER]
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 2, PhysicsRules.minimum_depth(speed, 0.02))
	holder.shape = box
	finish.add_child(holder)
	finish.position = Vector3(0, 0, -30)
	run.level.add_child(finish)
	run.register(finish)
	# near enough that a coasting raft reaches the line before the water stops it
	_put(run, Vector3(0, 0, -24), Vector3(0, 0, -speed))
	await _phase(run, RunPhase.Value.WON)


func test_g16_a_finish_touched_while_recovering_wins_one_tick_after() -> void:
	var app: AppRoot = await _play(OBSTACLE, {&"recovery_seconds": 1.0})
	var run: RunScope = await _active(app)
	var changes: Array = []
	run.bag.add(run.events.phase_changed.subscribe(func(change: PhaseChange) -> void:
		changes.append([change.to, run.ticker.tick])))
	_into_the_rock(run)
	await _phase(run, RunPhase.Value.RECOVERING)
	_put(run, run.level.finish.global_position)
	await _ticks(5)
	equal(run.phase, RunPhase.Value.RECOVERING, "remembered, not yet won")
	await _phase(run, RunPhase.Value.WON)
	equal(changes.map(func(c: Array) -> int: return c[0]),
		[RunPhase.Value.RECOVERING, RunPhase.Value.ACTIVE, RunPhase.Value.WON], "back first")
	if changes.size() == 3:
		equal(changes[2][1] - changes[1][1], 1, "the next tick")


func test_leaving_with_a_finish_remembered_gives_no_result() -> void:
	var app: AppRoot = await _play(OBSTACLE, {&"recovery_seconds": 5.0})
	var run: RunScope = await _active(app)
	var results: Array = []
	run.bag.add(run.events.run_finished.subscribe(func(result: RunResult) -> void: results.append(result)))
	_into_the_rock(run)
	await _phase(run, RunPhase.Value.RECOVERING)
	_put(run, run.level.finish.global_position)
	await _ticks(5)
	await app.flow.go_home_async()
	equal(results, [], "none")
	check(not app.router.holds(ScreenId.Value.RESULT), "no screen")


func test_a_pickup_is_taken_once_and_only_when_granted() -> void:
	var app: AppRoot = await _play(OBSTACLE, {&"energy_start": 50.0, &"passive_regen_per_second": 0.0})
	var run: RunScope = await _active(app)
	var bean := run.level.pickups[0]
	_put(run, bean.global_position)
	await _ticks(5)
	check(not bean.visible, "gone")
	equal(run.energy.value, 75.0, "granted")
	equal(run.referee.pickup_count, 1, "once")
	_put(run, Vector3.ZERO)
	await _ticks(3)
	_put(run, bean.global_position)
	await _ticks(5)
	equal(run.referee.pickup_count, 1, "not twice")


func test_a_pickup_touched_in_the_countdown_is_left_alone() -> void:
	var app: AppRoot = await _play(OBSTACLE, {&"countdown_seconds": 1.0})
	var run := app.scenes.current_run
	await _ticks(3)
	_put(run, run.level.pickups[0].global_position)
	await _active(app)
	await _ticks(3)
	check(run.level.pickups[0].visible, "still there")
	equal(run.referee.pickup_count, 0, "not granted")


func test_a_whirlpool_returns_the_raft_to_the_last_checkpoint() -> void:
	var app: AppRoot = await _play(OBSTACLE, {&"recovery_seconds": 2.0})
	var run: RunScope = await _active(app)
	var gate := run.level.checkpoints[0].global_position
	var pool := run.level.hazards[2].global_position
	_put(run, gate)
	await _ticks(5)
	equal(app.hud.filled_checkpoints(), 1, "passed")
	_put(run, pool)
	await _ticks(5)
	check(run.motor.global_position.distance_to(gate) < 0.5, "back at the gate: %s" % run.motor.global_position)
	equal(run.referee.hit_count, 1, "one hit")
	_put(run, pool)
	await _ticks(5)
	equal(run.phase, RunPhase.Value.RECOVERING, "still recovering")
	check(run.motor.global_position.distance_to(gate) < 0.5, "back again")
	equal(run.referee.hit_count, 1, "without a second hit")


func test_the_third_hit_loses() -> void:
	var app: AppRoot = await _play()
	var run: RunScope = await _active(app)
	var pool := run.level.hazards[2].global_position
	for attempt in 3:
		await _phase(run, RunPhase.Value.ACTIVE)
		_put(run, pool)
		await _ticks(5)
	equal(run.phase, RunPhase.Value.LOST, "out of attempts")
	check(app.router.holds(ScreenId.Value.RESULT), "shown")
	equal(app.result_view.title_label.text, "result.lost", "says so")


func test_the_sweeper_repeats_itself_and_stops_with_the_game() -> void:
	var app: AppRoot = await _play()
	for attempt in 2:
		var run: RunScope = await _active(app)
		var mover := run.level.movers[0]
		await until(func() -> bool: return run.ticker.tick >= 60, "tick 60")
		var hold := app.pause.acquire(PauseReason.Value.DEV_TOOL)
		var stopped := mover.position
		var tick := run.ticker.tick
		await _ticks(30)
		equal(mover.position, stopped, "still while paused")
		hold.dispose()
		# where it is depends on the tick alone
		var turn := fposmod(tick * 0.02 / mover.period_seconds + mover.phase, 1.0)
		var expected := Vector3(10, 0, -72) + mover.travel * (1.0 - absf(2.0 * turn - 1.0))
		check(stopped.distance_to(expected) < 0.001, "attempt %d at %s, expected %s" % [attempt, stopped, expected])
		await app.flow.retry_async()


func test_repeated_reports_count_once_and_a_flood_keeps_what_can_end_a_run() -> void:
	var resolver := ContactResolver.new()
	var log := RecordingLog.new()
	resolver.log = log
	for index in 3:
		resolver.report(ContactReport.new(ContactKind.Value.HAZARD, 5))
	equal(resolver._waiting.size(), 1, "one a tick")
	for id in range(100, 140):
		resolver.report(ContactReport.new(ContactKind.Value.PICKUP, id))
	resolver.report(ContactReport.new(ContactKind.Value.FINISH, 1))
	equal(resolver._waiting.size(), ContactResolver.CAPACITY, "bounded")
	check(resolver._waiting.any(func(c: ContactReport) -> bool: return c.kind == ContactKind.Value.FINISH),
		"the finish is kept")
	equal(log.levels.count(ILog.Level.ERROR), 1, "logged once")
