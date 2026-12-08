extends Node
## Logs what the hubs publish, and on every return to the menu names any app signal whose
## listener count has grown or shrunk since the first. Absent from release builds.

## Published too often to be worth a line each.
const MUTED := ["energy_changed"]
const APP := ["app_state_changed", "lifecycle_changed", "pause_changed", "low_memory",
	"profile_saved", "settings_changed"]
const RUN := ["phase_changed", "energy_changed", "hazard_hit", "checkpoint_reached",
	"pickup_collected", "run_finished"]

var _context: DevContext
var _baseline := {}
var _bag := SubscriptionBag.new()


func construct(context: DevContext) -> void:
	_context = context
	name = "SignalDiagnostics"
	for signal_name: String in APP:
		_watch(context.events.get(signal_name))
	_bag.add(context.events.app_state_changed.subscribe(_on_app_state))


func _exit_tree() -> void:
	_bag.dispose()


## How many listen to each app signal.
func counts() -> Dictionary:
	var found := {}
	for signal_name: String in APP:
		found[signal_name] = (_context.events.get(signal_name) as EventSignal).subscriber_count()
	return found


func _watch(hub: EventSignal) -> void:
	# a weak reference: the signal holds this callable
	hub.observer = _published.bind(weakref(hub))


func _on_app_state(state: AppState.Value) -> void:
	var run: RunScope = _context.scenes.current_run
	if state == AppState.Value.IN_RUN and run != null:
		for signal_name: String in RUN:
			_watch(run.events.get(signal_name))
	elif state == AppState.Value.MENU:
		_check_leaks.call_deferred()  # after others have finished with this menu


func _check_leaks() -> void:
	var now := counts()
	if _baseline.is_empty():
		_baseline = now
		return
	for signal_name: String in now:
		if now[signal_name] != _baseline[signal_name]:
			_context.log.write(ILog.Category.EVENTS, ILog.Level.WARNING, "Listeners of %s: %d at the first menu, %d now: %s"
				% [signal_name, _baseline[signal_name], now[signal_name],
				", ".join((_context.events.get(signal_name) as EventSignal).listeners())])


func _published(signal_name: String, value: Variant, hub: WeakRef) -> void:
	assert(OS.get_thread_caller_id() == OS.get_main_thread_id(), "published off the main thread: " + signal_name)
	if signal_name in MUTED or not _context.log.is_enabled(ILog.Category.EVENTS, ILog.Level.INFO):
		return
	var run: RunScope = _context.scenes.current_run
	var tick := run.ticker.tick if run != null and is_instance_valid(run.ticker) else 0
	var source := hub.get_ref() as EventSignal
	_context.log.write(ILog.Category.EVENTS, ILog.Level.INFO, "tick %d %s %s to %d"
		% [tick, signal_name, _text(value), source.subscriber_count() if source != null else 0])


func _text(value: Variant) -> String:
	if value is PhaseChange:
		return "%s>%s" % [RunPhase.Value.keys()[value.from], RunPhase.Value.keys()[value.to]]
	if value is HazardHitInfo:
		return "entity %d, hits %d" % [value.entity_id, value.hit_count]
	if value is PickupInfo:
		return "entity %d" % value.entity_id
	if value is CheckpointInfo:
		return "checkpoint %d" % value.index
	if value is RunResult:
		return RunOutcome.Value.keys()[value.outcome]
	return str(value) if typeof(value) != TYPE_OBJECT else ""
