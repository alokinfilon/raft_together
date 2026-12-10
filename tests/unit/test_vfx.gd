extends "res://tests/test_case.gd"
## CosmeticPool bounding, low-memory trimming, and VfxDirector event reactions.

const RecordingLog := preload("res://tests/support/recording_log.gd")


func test_cosmetic_pool_reuses_bounds_and_trims_on_low_memory() -> void:
	var root := Node3D.new()
	spawned.append(root)
	tree.root.add_child(root)

	var pool := CosmeticPool.new(root, 6, 8)
	equal(pool.idle_count(), 6, "prewarmed")
	equal(pool.active_count(), 0, "none active")

	var b1 := pool.spawn(VfxBurst.Kind.HAZARD_SPLASH, Vector3.ZERO)
	var b2 := pool.spawn(VfxBurst.Kind.PICKUP_SPARKLE, Vector3.ONE)
	check(b1 != null and b2 != null, "spawned")
	equal(pool.active_count(), 2, "two active")
	equal(pool.idle_count(), 4, "four idle")

	var freed := pool.trim_low_memory()
	equal(freed, 2, "trimmed idle down to keep count")
	equal(pool.idle_count(), CosmeticPool.LOW_MEMORY_KEEP_IDLE, "kept idle cap")
	equal(pool.capacity(), CosmeticPool.LOW_MEMORY_CAPACITY, "capacity lowered")

	# Advancing past lifetime returns active bursts to idle
	pool.step(2.0)
	equal(pool.active_count(), 0, "all finished")
	equal(pool.idle_count(), 4, "reclaimed")

	# Exceeding capacity recycles oldest rather than growing unbounded
	for i in 12:
		pool.spawn(VfxBurst.Kind.THRUST_PUFF, Vector3.ZERO)
	equal(pool.active_count(), CosmeticPool.LOW_MEMORY_CAPACITY, "bounded at capacity")

	pool.dispose()
	equal(root.get_child_count(), 0, "disposed cleanly")


func test_vfx_director_reacts_to_run_and_low_memory_events() -> void:
	var log := RecordingLog.new()
	var app_events := AppEvents.new(log)
	var run_events := RunEvents.new(log)
	var machine := RunStateMachine.new(run_events, log)
	var scope := RunScope.new(RunId.new(PackedByteArray([1, 2, 3, 4])), run_events, machine)
	var motor := RaftMotor.new()
	spawned.append(motor)
	tree.root.add_child(motor)
	scope.motor = motor
	var director := VfxDirector.new()
	spawned.append(director)
	tree.root.add_child(director)
	director.construct(scope, app_events, log)

	scope.events.hazard_hit.publish(HazardHitInfo.new(1, 1, -10.0))
	scope.events.pickup_collected.publish(PickupInfo.new(2, 25.0, 1))
	scope.events.checkpoint_reached.publish(CheckpointInfo.new(0))
	scope.events.phase_changed.publish(PhaseChange.new(RunPhase.Value.ACTIVE, RunPhase.Value.WON))
	equal(director.pool.active_count(), 3, "hit, checkpoint and win burst; a pickup shows none")

	app_events.low_memory.publish(MemoryPressure.Value.LOW)
	equal(director.pool.capacity(), CosmeticPool.LOW_MEMORY_CAPACITY, "low memory trimmed pool")

	director.dispose()
	scope.dispose()
	app_events.dispose()
