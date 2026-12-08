extends RefCounted
## Counts what a run could leave behind.


static func take(app: AppRoot) -> Dictionary:
	var found := {
		"nodes": app.get_tree().get_node_count(),
		"detached nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"levels": app.world.get_node(^"Play/LevelSlot").get_children().filter(
			func(n: Node) -> bool: return n is LevelRoot).size(),
		"holds content": app.scenes.holds_content(),
	}
	var run := app.scenes.current_run
	for name: String in ["app_state_changed", "lifecycle_changed", "pause_changed", "low_memory",
			"profile_saved", "settings_changed"]:
		found[name] = (app.events.get(name) as EventSignal).subscriber_count()
	if run != null:
		for name: String in ["phase_changed", "energy_changed", "hazard_hit", "checkpoint_reached",
				"pickup_collected", "run_finished"]:
			found[name] = (run.events.get(name) as EventSignal).subscriber_count()
		for index in run.pools.size():
			found["pool %d" % index] = run.pools[index].size()
	return found


## Empty when nothing differs; otherwise each difference by name.
static func differences(first: Dictionary, now: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for key: String in first:
		if first[key] != now.get(key):
			found.append("%s was %s, now %s" % [key, first[key], now.get(key)])
	return found
