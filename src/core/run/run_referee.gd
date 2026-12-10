class_name RunReferee
extends RefCounted
## The one judge of a run: contacts, timers and the outcome. It is the only one that asks for
## RECOVERING, WON or LOST. Time is counted in the ticks it is given, so a pause freezes it.

## take_respawn's answer when there is nothing to do. -1 means "to the start".
const NO_RESPAWN := -2
const EPSILON := 0.0001
const ACTION_COST := 20.0
const ACTION_COOLDOWN := 2.0

var hit_count := 0
var pickup_count := 0
var checkpoint_index := -1
## Null until the run is won or lost.
var result: RunResult

var _rules: RunRules
var _energy: EnergyModel
var _machine: RunStateMachine
var _events: RunEvents
var _run_id: RunId
var _level_id: String
var _log: ILog
var _reports: Array[ContactReport] = []
var _collected := {}
var _forced: Array[RunOutcome.Value] = []
var _finish_reached := false
var _respawn := NO_RESPAWN
## Ticks spent in the countdown or the current recovery.
var _timer_ticks := 0
var _play_ticks := 0
var _play_seconds := 0.0
var _countdown_left: float
var _shown_energy: int
var _last_action_serial := 0
var _action_cooldown := 0.0
var _action_pending := false


func _init(rules: RunRules, energy: EnergyModel, machine: RunStateMachine, events: RunEvents,
		run_id: RunId, level_id: String, log: ILog) -> void:
	_rules = rules
	_energy = energy
	_machine = machine
	_events = events
	_run_id = run_id
	_level_id = level_id
	_log = log
	_countdown_left = rules.countdown_seconds
	_shown_energy = ceili(energy.value - EPSILON)


## Hits that lose the run; 0 means no limit.
func attempt_limit() -> int:
	return _rules.attempt_limit


func countdown_left_seconds() -> float:
	return _countdown_left


## Removes the control the rules do not allow. The action press always passes.
func gate(raw: RaftIntent) -> RaftIntent:
	match _machine.phase:
		RunPhase.Value.ACTIVE:
			return RaftIntent.new(raw.steer, raw.thrust and _energy.can_thrust(), raw.action_serial)
		RunPhase.Value.RECOVERING:
			return RaftIntent.new(raw.steer, false, raw.action_serial)
	return RaftIntent.new(0.0, false, raw.action_serial)


## Kept until the next step. Ignored unless the run is being played.
func report(contact: ContactReport) -> void:
	if _is_playing():
		_reports.append(contact)


## For development tools. Judged like any other fact, and only while ACTIVE.
func force(outcome: RunOutcome.Value) -> bool:
	if _machine.phase != RunPhase.Value.ACTIVE:
		_log.write(ILog.Category.RUN, ILog.Level.WARNING, "Forced %s refused in %s"
			% [RunOutcome.Value.keys()[outcome], RunPhase.Value.keys()[_machine.phase]])
		return false
	_forced.append(outcome)
	return true


## The checkpoint to put the raft back at, once, or NO_RESPAWN.
func take_respawn() -> int:
	var at := _respawn
	_respawn = NO_RESPAWN
	return at


func take_action() -> bool:
	var due := _action_pending
	_action_pending = false
	return due


## Runs after the physics step of the tick. It asks for one phase change at most.
func step(tick: int, delta_seconds: float, applied: RaftIntent) -> void:
	if _machine.phase == RunPhase.Value.COUNTDOWN:
		_last_action_serial = applied.action_serial
		_count_down(delta_seconds)
		_announce_energy()
	elif _is_playing():
		_judge(tick, delta_seconds, applied)


func _is_playing() -> bool:
	return _machine.phase == RunPhase.Value.ACTIVE or _machine.phase == RunPhase.Value.RECOVERING


func _count_down(delta_seconds: float) -> void:
	_timer_ticks += 1
	_countdown_left = maxf(0.0, _rules.countdown_seconds - _timer_ticks * delta_seconds)
	if _countdown_left <= EPSILON:
		_timer_ticks = 0
		_machine.try_move(RunPhase.Value.ACTIVE)


func _judge(tick: int, delta_seconds: float, applied: RaftIntent) -> void:
	var recovering := _machine.phase == RunPhase.Value.RECOVERING
	_play_ticks += 1
	_play_seconds += delta_seconds
	_energy.consume(delta_seconds, applied.thrust)
	if _action_cooldown > 0.0:
		_action_cooldown = maxf(0.0, _action_cooldown - delta_seconds)
	var action_fired := false
	if not recovering and applied.action_serial != _last_action_serial:
		_last_action_serial = applied.action_serial
		if _action_cooldown <= 0.0 and _energy.value >= ACTION_COST:
			_energy.add(-ACTION_COST)
			_action_cooldown = ACTION_COOLDOWN
			_action_pending = true
			action_fired = true
	elif recovering:
		_last_action_serial = applied.action_serial

	# the order contacts arrived in must not matter
	var contacts := _reports
	_reports = []
	contacts.sort_custom(func(a: ContactReport, b: ContactReport) -> bool:
		return a.kind < b.kind or (a.kind == b.kind and a.entity_id < b.entity_id))

	var pickups: Array[PickupInfo] = []
	var hit: HazardHitInfo
	var checkpoint: CheckpointInfo
	var blasted := false
	for contact in contacts:
		match contact.kind:
			ContactKind.Value.PICKUP:
				if not _collected.has(contact.entity_id):
					_collected[contact.entity_id] = true
					pickup_count += 1
					_energy.add(contact.energy_delta)
					pickups.append(PickupInfo.new(contact.entity_id, contact.energy_delta, tick))
			ContactKind.Value.HAZARD, ContactKind.Value.OUT_OF_BOUNDS:
				if contact.kind == ContactKind.Value.OUT_OF_BOUNDS:
					_respawn = checkpoint_index
				# recovering is a grace period, and one tick holds one hit
				if not recovering and hit == null:
					hit_count += 1
					_energy.add(contact.energy_delta)
					hit = HazardHitInfo.new(contact.entity_id, hit_count, contact.energy_delta)
			ContactKind.Value.BLAST:
				# back to the checkpoint, and no try is used up. One blast until the raft is moved.
				if _respawn == NO_RESPAWN:
					_respawn = checkpoint_index
					if hit == null:
						hit = HazardHitInfo.new(contact.entity_id, hit_count, 0.0)
						blasted = true
			ContactKind.Value.CHECKPOINT:
				if contact.checkpoint_index > checkpoint_index:
					checkpoint_index = contact.checkpoint_index
					checkpoint = CheckpointInfo.new(checkpoint_index, contact.entity_id, tick)
			ContactKind.Value.FINISH:
				_finish_reached = true

	_decide(recovering, hit, blasted, delta_seconds)

	for info in pickups:
		_events.pickup_collected.publish(info)
	if hit != null:
		_events.hazard_hit.publish(hit)
	if checkpoint != null:
		_events.checkpoint_reached.publish(checkpoint)
	_announce_energy()
	if action_fired:
		_events.action_used.publish(tick)
	if result != null:
		_events.run_finished.publish(result)


func _decide(recovering: bool, hit: HazardHitInfo, blasted: bool, delta_seconds: float) -> void:
	if recovering:
		# a finish reached now stays remembered until the run is ACTIVE again
		_timer_ticks += 1
		if _timer_ticks * delta_seconds + EPSILON >= _rules.recovery_seconds:
			_timer_ticks = 0
			_machine.try_move(RunPhase.Value.ACTIVE)
		return
	var win := _finish_reached or RunOutcome.Value.WON in _forced
	var lose := RunOutcome.Value.LOST in _forced \
		or (hit != null and not blasted and _rules.attempt_limit > 0 and hit_count >= _rules.attempt_limit) \
		or (_rules.empty_energy_ends_run and _energy.value <= 0.0)
	_forced.clear()
	if win and (_rules.win_beats_fail or not lose):
		_end(RunOutcome.Value.WON)
	elif lose:
		_end(RunOutcome.Value.LOST)
	elif hit != null:
		_timer_ticks = 0
		_machine.try_move(RunPhase.Value.RECOVERING)


func _end(outcome: RunOutcome.Value) -> void:
	if not _machine.try_move(RunPhase.Value.WON if outcome == RunOutcome.Value.WON else RunPhase.Value.LOST):
		return
	_respawn = NO_RESPAWN
	result = RunResult.new()
	result.run_id = _run_id
	result.level_id = _level_id
	result.outcome = outcome
	result.ticks = _play_ticks
	result.seconds = _play_seconds
	result.hit_count = hit_count
	result.pickup_count = pickup_count
	result.checkpoint_index = checkpoint_index


func _announce_energy() -> void:
	var now := ceili(_energy.value - EPSILON)
	if now == _shown_energy:
		return
	_shown_energy = now
	_events.energy_changed.publish(EnergyChange.new(_energy.value, _energy.maximum))
