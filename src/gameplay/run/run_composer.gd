class_name RunComposer
extends RefCounted
## Builds one run inside the play scene. A cancelled or failed compose leaves nothing behind.

## Pooled instances made in one frame while the loading cover is up.
const PREWARMED_PER_FRAME := 4
## How long a blown-up raft stays where it was: 0.8 s of ticks.
const BLAST_HOLD_TICKS := 40

var _frame: Signal
var _log: ILog
var _app_events: AppEvents


func _init(app_events: AppEvents, frame: Signal, log: ILog) -> void:
	_app_events = app_events
	_frame = frame
	_log = log


func compose_async(request: RunRequest, play_root: Node, cancel: CancelFlag) -> ComposeResult:
	if cancel.cancelled:
		return ComposeResult.new(OpStatus.Value.CANCELLED)
	if not is_instance_valid(play_root):
		return ComposeResult.new(OpStatus.Value.FAILED, null, "no play scene")
	var missing := _missing(request)
	if not missing.is_empty():
		return _failed(request, missing)

	var events := RunEvents.new(_log)
	var machine := RunStateMachine.new(events, _log)
	var scope := RunScope.new(RunId.new(Crypto.new().generate_random_bytes(16)), events, machine)

	# first, so that no one else reacts to a result before it is applied
	if request.on_finished.is_valid():
		scope.bag.add(events.run_finished.subscribe(request.on_finished))
	var rules := request.level.tuning.to_rules()
	scope.energy = EnergyModel.new(rules)
	scope.referee = RunReferee.new(rules, scope.energy, machine, events, scope.run_id, request.level.id, _log)

	# a new attempt starts with nothing held; so do a pause and the start of play
	var source := request.intent
	source.reset()
	scope.intent = source
	scope.bag.add(_app_events.pause_changed.subscribe(func(paused: bool) -> void:
		if paused:
			source.reset()))
	scope.bag.add(events.phase_changed.subscribe(func(change: PhaseChange) -> void:
		if change.from == RunPhase.Value.COUNTDOWN and change.to == RunPhase.Value.ACTIVE:
			source.reset()))

	var run_root := Node.new()
	run_root.name = "RunRoot"
	play_root.add_child(run_root)
	scope.own(_remove.bind(run_root))

	var instance := request.level_prefab.instantiate()
	var level := instance as LevelRoot
	var wrong := "the level's root is not a LevelRoot" if level == null else ", ".join(level.problems())
	if not wrong.is_empty():
		instance.free()
		scope.dispose()
		return _failed(request, wrong)
	var definition := request.level.raft
	var raft := definition.prefab.instantiate()
	var motor := raft as RaftMotor
	if motor == null:
		raft.free()
		instance.free()
		scope.dispose()
		return _failed(request, "the raft needs a motor")

	request.anchor.level_slot.add_child(level)
	scope.own(_remove.bind(level))
	scope.level = level
	scope.contacts.log = _log
	_register(scope, level)
	# a pickup leaves only once the referee has granted it
	scope.bag.add(events.pickup_collected.subscribe(func(info: PickupInfo) -> void:
		var pickup := scope.entity(info.entity_id) as PickupComponent
		if pickup != null:
			pickup.consume()))
	request.anchor.level_slot.add_child(motor)
	scope.own(_remove.bind(motor))
	motor.construct(definition, _pose(level.start), _log, scope.contacts,
		level.global_transform * level.play_bounds)
	scope.motor = motor
	request.anchor.camera.bind(motor)
	scope.own(request.anchor.camera.unbind)
	scope.bag.add(scope.events.hazard_hit.subscribe(func(hit: HazardHitInfo) -> void:
		request.anchor.camera.add_shake(0.5, 0.35)
		var zone := scope.entity(hit.entity_id) as HazardComponent
		if zone != null and zone.definition.blasts:
			scope.ticker.hold_ticks = BLAST_HOLD_TICKS))

	var checkpoints: Array[RaftPose] = []
	for marker in level.checkpoints:
		checkpoints.append(_pose(marker))
	var movers: Array[IRunMover] = []
	for mover in level.movers:
		movers.append(mover.construct())
	# pools are released before the level they put things into
	for index in level.spawners.size():
		var spawner := level.spawners[index]
		var label := "%s/%s" % [request.level.id, spawner.name]
		var pool := ActorPool.new(spawner.actor, spawner.max_live, spawner.overflow, label, _log)
		pool.on_return = scope.release
		scope.own(pool.dispose)
		scope.pools.append(pool)
		# the same choices on every attempt at a level
		var dice_seed := hash("%s/%d" % [request.level.id, index])
		_log.write(ILog.Category.RUN, ILog.Level.INFO, "Spawner %s seed %d" % [label, dice_seed])
		movers.append(spawner.construct(pool, scope.register, dice_seed))
	var bound := source as IRunBoundSource
	if bound != null:
		var path := PackedVector3Array()
		for point in level.waypoints:
			path.append(point.global_position)
		bound.bind(path, motor.pose)
		scope.own(bound.unbind)
	var ticker := RunTicker.new()
	ticker.name = "RunTicker"
	ticker.construct(machine, source, motor, movers, scope.referee, scope.contacts, _log, checkpoints)
	ticker.respawned = func() -> void:
		for spawner in level.spawners:
			if spawner.reset_on_respawn:
				spawner.return_all()
	run_root.add_child(ticker)
	scope.ticker = ticker
	var vfx := VfxDirector.new()
	vfx.name = "VfxDirector"
	run_root.add_child(vfx)
	vfx.construct(scope, _app_events, _log)
	scope.own(vfx.dispose)

	var made := 0
	for pool in scope.pools:
		while pool.prewarm_one():
			made += 1
			if made % PREWARMED_PER_FRAME == 0:
				await _frame
				if cancel.cancelled:
					scope.dispose()
					return ComposeResult.new(OpStatus.Value.CANCELLED)
	await _frame
	if cancel.cancelled:
		scope.dispose()
		return ComposeResult.new(OpStatus.Value.CANCELLED)
	return ComposeResult.new(OpStatus.Value.SUCCEEDED, scope)


## Empty when the request can be composed.
func _missing(request: RunRequest) -> String:
	if request.intent == null:
		return "no intent source"
	if request.anchor == null or not request.anchor.is_complete():
		return "no play scene anchor"
	if request.level == null:
		return "no level definition"
	if request.level_prefab == null:
		return "no level prefab"
	return ", ".join(request.level.problems())


func _failed(request: RunRequest, why: String) -> ComposeResult:
	var id := request.level.id if request.level != null else "?"
	_log.failure(ILog.Category.RUN, "compose " + id, why)
	return ComposeResult.new(OpStatus.Value.FAILED, null, why)


## Ids in the order of the level's own lists, so they are the same every time.
func _register(scope: RunScope, level: LevelRoot) -> void:
	scope.register(level.finish)
	for list: Array in [level.checkpoints, level.hazards, level.pickups]:
		for zone: ContactZone in list:
			scope.register(zone)


func _pose(node: Node3D) -> RaftPose:
	return RaftPose.new(node.global_position, node.global_rotation.y)


## Deactivated at once; destroyed at the end of the frame.
func _remove(node: Node) -> void:
	if not is_instance_valid(node):
		return
	node.process_mode = Node.PROCESS_MODE_DISABLED
	node.queue_free()
