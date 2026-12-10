class_name VfxDirector
extends Node
## Drives pooled 3D VFX bursts and raft emitters from run events and trims on low memory.

const BLAST_GONE_SECONDS := 0.85

var pool: CosmeticPool
var rig: RaftVfxRig

var _run: RunScope
var _app_events: AppEvents
var _log: ILog
var _bag := SubscriptionBag.new()


func construct(run: RunScope, app_events: AppEvents, log: ILog) -> void:
	_run = run
	_app_events = app_events
	_log = log

	var pool_root := Node3D.new()
	pool_root.name = "VfxPoolRoot"
	add_child(pool_root)
	pool = CosmeticPool.new(pool_root)

	rig = RaftVfxRig.new()
	rig.name = "RaftVfxRig"
	add_child(rig)
	rig.construct(_run.motor)

	_bag.add(_run.events.hazard_hit.subscribe(_on_hazard_hit))
	_bag.add(_run.events.pickup_collected.subscribe(_on_pickup_collected))
	_bag.add(_run.events.checkpoint_reached.subscribe(_on_checkpoint_reached))
	_bag.add(_run.events.action_used.subscribe(_on_action_used))
	_bag.add(_run.events.phase_changed.subscribe(_on_phase_changed))
	if _app_events != null:
		_bag.add(_app_events.low_memory.subscribe(_on_low_memory))


func _process(delta: float) -> void:
	if pool != null:
		pool.step(delta)
	if rig != null and _run != null:
		rig.step(delta, _run.phase == RunPhase.Value.ACTIVE)


func dispose() -> void:
	_bag.dispose()
	if pool != null:
		pool.dispose()
		pool = null
	_run = null


func _on_hazard_hit(hit: HazardHitInfo) -> void:
	var zone := _run.entity(hit.entity_id) as HazardComponent if _run != null else null
	if zone != null and zone.definition.blasts and pool != null and _run.motor != null:
		var here := _run.motor.global_position + Vector3(0.0, 0.8, 0.0)
		pool.spawn(VfxBurst.Kind.BLAST, here)
		pool.spawn(VfxBurst.Kind.BLAST_SMOKE, here)
		if rig != null:
			rig.vanish(BLAST_GONE_SECONDS)
		return
	if pool != null and _run != null and _run.motor != null:
		pool.spawn(VfxBurst.Kind.HAZARD_SPLASH, _run.motor.global_position + Vector3(0.0, 0.4, 0.0))
	if rig != null:
		rig.flash_hit()


func _on_pickup_collected(info: PickupInfo) -> void:
	if pool == null or _run == null:
		return
	var at := _run.motor.global_position if _run.motor != null else Vector3.ZERO
	var zone := _run.entity(info.entity_id)
	if zone != null:
		at = zone.global_position
	pool.spawn(VfxBurst.Kind.PICKUP_SPARKLE, at)


func _on_checkpoint_reached(_info: CheckpointInfo) -> void:
	if pool != null and _run != null and _run.motor != null:
		pool.spawn(VfxBurst.Kind.CHECKPOINT_RING, _run.motor.global_position + Vector3(0.0, 0.6, 0.0))


func _on_action_used(_tick: int) -> void:
	if pool != null and _run != null and _run.motor != null:
		var back := _run.motor.global_transform.basis.z
		pool.spawn(VfxBurst.Kind.THRUST_PUFF, _run.motor.global_position + back * 1.5, back)


func _on_phase_changed(change: PhaseChange) -> void:
	if change.to == RunPhase.Value.WON and pool != null and _run != null and _run.motor != null:
		pool.spawn(VfxBurst.Kind.FINISH_CONFETTI, _run.motor.global_position + Vector3(0.0, 1.0, 0.0))


func _on_low_memory(_pressure: MemoryPressure.Value) -> void:
	if pool == null:
		return
	var freed := pool.trim_low_memory()
	if _log != null:
		_log.write(ILog.Category.PERF, ILog.Level.INFO, "Low memory trimmed %d cosmetic VFX" % freed)
