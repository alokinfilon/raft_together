class_name RunComposer
extends RefCounted
## Builds one run inside the play scene. A cancelled or failed compose leaves nothing behind.

var _countdown_ticks: int
var _frame: Signal
var _log: ILog
var _app_events: AppEvents


func _init(countdown_ticks: int, app_events: AppEvents, frame: Signal, log: ILog) -> void:
	_countdown_ticks = countdown_ticks
	_app_events = app_events
	_frame = frame
	_log = log


func compose_async(request: RunRequest, play_root: Node, cancel: CancelFlag) -> ComposeResult:
	if cancel.cancelled:
		return ComposeResult.new(OpStatus.Value.CANCELLED)
	if not is_instance_valid(play_root):
		return ComposeResult.new(OpStatus.Value.FAILED, null, "no play scene")
	if request.intent == null:
		return ComposeResult.new(OpStatus.Value.FAILED, null, "no intent source")

	var events := RunEvents.new(_log)
	var machine := RunStateMachine.new(events, _log)
	var scope := RunScope.new(RunId.new(Crypto.new().generate_random_bytes(16)), events, machine)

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

	var movers: Array[IRunMover] = []
	var raft := play_root.get_node_or_null(^"LevelSlot/PlaceholderRaft") as Node3D
	if raft != null:
		movers.append(PlaceholderBob.new(raft))

	var ticker := RunTicker.new()
	ticker.name = "RunTicker"
	ticker.construct(machine, source, movers, PlaceholderCountdown.new(_countdown_ticks))
	run_root.add_child(ticker)
	scope.ticker = ticker

	await _frame
	if cancel.cancelled:
		scope.dispose()
		return ComposeResult.new(OpStatus.Value.CANCELLED)
	return ComposeResult.new(OpStatus.Value.SUCCEEDED, scope)


## Deactivated at once; destroyed at the end of the frame.
func _remove(run_root: Node) -> void:
	if not is_instance_valid(run_root):
		return
	run_root.process_mode = Node.PROCESS_MODE_DISABLED
	run_root.queue_free()
