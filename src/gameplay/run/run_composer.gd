class_name RunComposer
extends RefCounted
## Builds one run inside the play scene. A cancelled or failed compose leaves nothing behind.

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
		_log.failure(ILog.Category.RUN, "compose", missing)
		return ComposeResult.new(OpStatus.Value.FAILED, null, missing)

	var events := RunEvents.new(_log)
	var machine := RunStateMachine.new(events, _log)
	var scope := RunScope.new(RunId.new(Crypto.new().generate_random_bytes(16)), events, machine)

	# first, so that no one else reacts to a result before it is applied
	if request.on_finished.is_valid():
		scope.bag.add(events.run_finished.subscribe(request.on_finished))
	var rules := request.tuning.to_rules()
	scope.energy = EnergyModel.new(rules)
	scope.referee = RunReferee.new(rules, scope.energy, machine, events, scope.run_id, request.level_id, _log)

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

	var level := request.level_prefab.instantiate() as Node3D
	request.anchor.level_slot.add_child(level)
	scope.own(_remove.bind(level))
	var start := level.get_node_or_null(^"Start") as Node3D
	var motor := request.raft.prefab.instantiate() as RaftMotor
	if start == null or motor == null:
		if motor != null:
			motor.free()
		scope.dispose()
		_log.failure(ILog.Category.RUN, "compose", "the level needs a Start and the raft a motor")
		return ComposeResult.new(OpStatus.Value.FAILED, null, "bad content")
	request.anchor.level_slot.add_child(motor)
	scope.own(_remove.bind(motor))
	motor.construct(request.raft, RaftPose.new(start.global_position, start.global_rotation.y), _log, scope.contacts)
	scope.motor = motor
	request.anchor.camera.bind(motor)
	scope.own(request.anchor.camera.unbind)

	var movers: Array[IRunMover] = []
	var ticker := RunTicker.new()
	ticker.name = "RunTicker"
	ticker.construct(machine, source, motor, movers, scope.referee, scope.contacts, _log)
	run_root.add_child(ticker)
	scope.ticker = ticker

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
	if request.level_prefab == null:
		return "no level"
	if request.raft == null:
		return "no raft"
	if request.tuning == null:
		return "no tuning"
	return ", ".join(request.raft.problems() + request.tuning.problems())


## Deactivated at once; destroyed at the end of the frame.
func _remove(node: Node) -> void:
	if not is_instance_valid(node):
		return
	node.process_mode = Node.PROCESS_MODE_DISABLED
	node.queue_free()
