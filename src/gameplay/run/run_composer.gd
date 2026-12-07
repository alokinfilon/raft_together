class_name RunComposer
extends RefCounted
## Builds one run inside the play scene. A cancelled or failed compose leaves nothing behind.

var _countdown_ticks: int
var _frame: Signal
var _log: ILog


func _init(countdown_ticks: int, frame: Signal, log: ILog) -> void:
	_countdown_ticks = countdown_ticks
	_frame = frame
	_log = log


func compose_async(_request: RunRequest, play_root: Node, cancel: CancelFlag) -> ComposeResult:
	if cancel.cancelled:
		return ComposeResult.new(OpStatus.Value.CANCELLED)
	if not is_instance_valid(play_root):
		return ComposeResult.new(OpStatus.Value.FAILED, null, "no play scene")

	var events := RunEvents.new(_log)
	var machine := RunStateMachine.new(events, _log)
	var scope := RunScope.new(RunId.new(Crypto.new().generate_random_bytes(16)), events, machine)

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
	ticker.construct(machine, movers, PlaceholderCountdown.new(_countdown_ticks))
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
