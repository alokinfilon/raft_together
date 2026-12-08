extends "res://tests/test_case.gd"
## The pool's contract, and spawners inside a running level.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const RecordingLog := preload("res://tests/support/recording_log.gd")
const DRIFTER := preload("res://scenes/hazards/hazard_drifter.tscn")
const BEAN := preload("res://scenes/pickups/pickup_energy.tscn")


func _pool(capacity: int, overflow: ActorPool.Overflow = ActorPool.Overflow.REFUSE_AND_LOG,
		scene: PackedScene = DRIFTER) -> ActorPool:
	return ActorPool.new(scene, capacity, overflow, "test", RecordingLog.new())


func test_a_full_pool_refuses_recycles_or_grows_as_told() -> void:
	var refusing := _pool(2)
	check(refusing.rent() != null and refusing.rent() != null, "two")
	check(refusing.rent() == null, "refused")
	equal([refusing.refusals, refusing.size()], [1, 2], "counted")
	refusing.dispose()

	var recycling := _pool(2, ActorPool.Overflow.RECYCLE_OLDEST)
	var first := recycling.rent()
	var second := recycling.rent()
	var third := recycling.rent()
	check(not recycling.is_live(first) and recycling.is_live(second) and recycling.is_live(third), "oldest goes")
	equal([recycling.recycles, recycling.size(), recycling.live_count()], [1, 2, 2], "counted")
	recycling.dispose()

	var growing := _pool(1, ActorPool.Overflow.GROW_AND_LOG)
	growing.rent()
	check(growing.rent() != null, "grew")
	equal([growing.grown, growing.size()], [1, 2], "counted")
	growing.dispose()


func test_a_handle_cannot_return_twice_or_return_a_later_life() -> void:
	var pool := _pool(1)
	var old := pool.rent()
	check(pool.give_back(old), "returned")
	check(not pool.give_back(old), "not twice")
	var new := pool.rent()
	check(not pool.give_back(old), "the old handle cannot take the new one back")
	check(pool.is_live(new) and pool.node(old) == null, "still out")
	pool.dispose()


func test_prewarm_makes_them_all_and_dispose_frees_even_the_live_ones() -> void:
	var pool := _pool(3)
	while pool.prewarm_one():
		pass
	equal(pool.size(), 3, "made")
	var live := pool.node(pool.rent())
	var holder := Node3D.new()
	spawned.append(holder)
	tree.root.add_child(holder)
	holder.add_child(live)
	pool.dispose()
	pool.dispose()
	check(not is_instance_valid(live), "freed")
	check(pool.rent() == null and not pool.prewarm_one(), "closed")


func test_a_returned_instance_is_like_a_new_one() -> void:
	for scene: PackedScene in [DRIFTER, BEAN]:
		var pool := _pool(1, ActorPool.Overflow.REFUSE_AND_LOG, scene)
		var handle := pool.rent()
		var zone := pool.zone(handle)
		var holder := Node3D.new()
		spawned.append(holder)
		tree.root.add_child(holder)
		zone.construct(7, ContactResolver.new())
		holder.add_child(pool.node(handle))
		if zone is PickupComponent:
			(zone as PickupComponent).consume()
		await frames(2)
		pool.give_back(handle)
		await frames(2)
		var again := pool.rent()
		check(pool.zone(again) == zone, "the same instance")
		equal(zone.entity_id, 0, "no id")
		equal(zone.body_entered.get_connections().size(), 0, "no listener")
		check(zone.visible and zone.monitoring, "shown and sensing")
		check(pool.node(again).get_parent() == null, "outside the tree")
		pool.dispose()


func _play(changes: Dictionary = {}) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var wanted := {&"countdown_seconds": 0.1, &"recovery_seconds": 0.4}
	wanted.merge(changes, true)
	use_fixtures(app, wanted)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	equal(await app.flow.play_level_async(OBSTACLE), OpStatus.Value.SUCCEEDED, "play")
	return app


## Waits in game ticks; some waits are longer than until() allows.
func _until_tick(run: RunScope, tick: int) -> void:
	time_limit_msec = 40000
	while run.ticker.tick < tick:
		await tree.physics_frame


func test_the_spawner_keeps_its_schedule_and_its_size() -> void:
	var app: AppRoot = await _play()
	var run := app.scenes.current_run
	var spawner := run.level.spawners[0]
	var pool := run.pools[0]
	equal([pool.size(), pool.live_count()], [2, 0], "made before play")
	await _until_tick(run, 52)
	equal(spawner.spawned().size(), 1, "the first after a second")
	var first_zone := ActorPool.zone_of(spawner.spawned()[0])
	var first_id := first_zone.entity_id
	var where := spawner.spawned()[0].position
	var hold := app.pause.acquire(PauseReason.Value.DEV_TOOL)
	for index in 60:
		await tree.physics_frame
	equal(spawner.spawned()[0].position, where, "paused with the game")
	hold.dispose()
	await _until_tick(run, 305)
	equal(spawner.spawned().size(), 2, "the second five seconds later")
	await _until_tick(run, 410)
	equal(spawner.spawned().size(), 1, "the first has had its time")
	check(run.entity(first_id) == null, "its id is gone")
	await _until_tick(run, 555)
	var ids := spawner.spawned().map(func(n: Node3D) -> int: return ActorPool.zone_of(n).entity_id)
	check(not first_id in ids, "a new life has a new id: %s" % [ids])
	equal([pool.size(), pool.refusals, pool.high_water], [2, 0, 2], "nothing made or refused")


func test_every_attempt_makes_the_same_choices() -> void:
	var app: AppRoot = await _play()
	var chosen: Array = []
	for attempt in 2:
		var run := app.scenes.current_run
		await _until_tick(run, 52)
		chosen.append(run.level.spawners[0].spawned()[0].position.z)
		await app.flow.retry_async()
	equal(chosen[0], chosen[1], "same offset")
	check(chosen[0] != 0.0, "it did choose")


func test_a_spawned_hazard_is_one_hit() -> void:
	var app: AppRoot = await _play()
	var run := app.scenes.current_run
	await _until_tick(run, 52)
	var log_node := run.level.spawners[0].spawned()[0]
	var zone := ActorPool.zone_of(log_node)
	run.motor.teleport(RaftPose.new(Vector3(zone.global_position.x, 0, zone.global_position.z)))
	for index in 30:
		await tree.physics_frame
	equal(run.referee.hit_count, 1, "once")


func test_a_spawner_can_clear_itself_on_a_respawn() -> void:
	var app: AppRoot = await _play()
	var run := app.scenes.current_run
	var spawner := run.level.spawners[0]
	spawner.reset_on_respawn = true
	await _until_tick(run, 52)
	equal(spawner.spawned().size(), 1, "one out")
	run.contacts.report(ContactReport.new(ContactKind.Value.OUT_OF_BOUNDS, 999))
	await _until_tick(run, run.ticker.tick + 4)
	equal(spawner.spawned().size(), 0, "cleared")
	equal(run.pools[0].size(), 2, "kept for later")


func test_quitting_while_the_pool_is_made_leaves_nothing() -> void:
	var app: AppRoot = await _play()
	await app.flow.go_home_async()
	app.flow.play_level_async(OBSTACLE)
	app.lifecycle.back_requested()
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU and not app.scenes.is_busy(), "menu")
	await frames(3)
	check(app.scenes.current_run == null, "no run")
	equal(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), 0, "no pooled instance")
