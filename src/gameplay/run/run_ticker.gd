class_name RunTicker
extends Node
## The only gameplay object stepped by the physics loop. It sits under a pausable node.
##
## Godot delivers the contacts of a physics step at the start of the next physics frame,
## before any _physics_process. So the post step of tick N runs there, first.

## The run clock: ticks stepped so far. Wall time is never used for rules.
var tick := 0
## The last tick whose post step has run.
var stepped_tick := 0
## The intent in force for the current tick.
var applied := RaftIntent.new()
## Called when the raft has been put back somewhere. May be empty.
var respawned := Callable()
## Ticks to wait, the raft held still, before a respawn that is due is carried out.
var hold_ticks := 0

var _machine: RunStateMachine
var _movers: Array[IRunMover]
var _referee: RunReferee
var _contacts: ContactResolver
var _log: ILog
## The rendered frame being caught up, and the ticks run in it.
var _frame := -1
var _in_frame := 0
var _source: IIntentSource
var _motor: RaftMotor
## Where each checkpoint puts the raft.
var _checkpoints: Array[RaftPose] = []
var _post_due := false
var _stopped := true


func construct(machine: RunStateMachine, source: IIntentSource, motor: RaftMotor,
		movers: Array[IRunMover], referee: RunReferee,
		contacts: ContactResolver, log: ILog, checkpoints: Array[RaftPose] = []) -> void:
	_machine = machine
	_source = source
	_motor = motor
	_movers = movers
	_referee = referee
	_contacts = contacts
	_log = log
	_checkpoints = checkpoints
	_stopped = false


## A mover is posed from run time, in the pre step of every tick.
func add_mover(mover: IRunMover) -> void:
	_movers.append(mover)


func stop() -> void:
	_stopped = true
	_post_due = false


func _physics_process(delta: float) -> void:
	if _stopped:
		return
	if _post_due:
		_post_due = false
		_contacts.flush(_referee)
		_referee.step(tick, delta, applied)
		stepped_tick = tick
	var phase := _machine.phase
	if phase != RunPhase.Value.COUNTDOWN and phase != RunPhase.Value.ACTIVE and phase != RunPhase.Value.RECOVERING:
		return
	tick += 1
	_watch_catch_up()
	applied = _referee.gate(_source.sample(tick))
	var checkpoint := RunReferee.NO_RESPAWN
	if hold_ticks > 0:
		hold_ticks -= 1
		applied = RaftIntent.new()
		_motor.linear_velocity = Vector3.ZERO
	else:
		checkpoint = _referee.take_respawn()
	if checkpoint != RunReferee.NO_RESPAWN:
		if checkpoint >= 0 and checkpoint < _checkpoints.size():
			_motor.teleport(_checkpoints[checkpoint])
		else:
			_motor.respawn()
		_source.reset()  # nothing held carries over to the new place
		if respawned.is_valid():
			respawned.call()
	_motor.apply(applied)
	if _referee.take_action():
		_motor.apply_burst()
	var run_time := tick * delta
	for mover in _movers:
		mover.pose(run_time)
	_post_due = true


## The engine runs at most this many ticks for one frame and drops the rest of the time.
func _watch_catch_up() -> void:
	var frame := Engine.get_process_frames()
	if frame != _frame:
		_frame = frame
		_in_frame = 0
	_in_frame += 1
	if _in_frame == Engine.max_physics_steps_per_frame:
		_log.write(ILog.Category.PERF, ILog.Level.WARNING,
			"Frame hitch: catch-up stopped at %d ticks" % _in_frame)
