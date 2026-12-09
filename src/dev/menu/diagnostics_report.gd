extends RefCounted
## The facts a bug report needs, as plain text. Never carries a device identifier, the profile's
## contents, typed text or a file path of the player's. Absent from release builds.

const FOLDER := "user://reports"
const FAULT_FILE := "user://dev_save_fault.txt"


## Name and value pairs, in the order they are written.
static func facts(context: DevContext) -> Array[PackedStringArray]:
	var found: Array[PackedStringArray] = []
	var build := context.build
	found.append(PackedStringArray(["build", build.version if build != null else "unknown"]))
	found.append(PackedStringArray(["commit", build.commit if build != null else "unknown"]))
	found.append(PackedStringArray(["variant", build.channel if build != null else "unknown"]))
	found.append(PackedStringArray(["level", context.scenes.level_id]))
	found.append(PackedStringArray(["app state", AppState.Value.keys()[context.flow.state]]))
	var run: RunScope = context.scenes.current_run
	if run == null:
		found.append(PackedStringArray(["run", "none"]))
	else:
		found.append(PackedStringArray(["run phase", RunPhase.Value.keys()[run.phase]]))
		found.append(PackedStringArray(["energy", "%.1f" % run.energy.value]))
		found.append(PackedStringArray(["hits", str(run.referee.hit_count)]))
		found.append(PackedStringArray(["checkpoint", str(run.referee.checkpoint_index)]))
		if is_instance_valid(run.ticker):
			found.append(PackedStringArray(["tick", str(run.ticker.tick)]))
			var intent: RaftIntent = run.ticker.applied
			found.append(PackedStringArray(["intent", "steer %+.2f thrust %s action %d"
				% [intent.steer, str(intent.thrust), intent.action_serial]]))
		found.append(PackedStringArray(["pools", str(run.pools.size())]))
	var holds := PackedStringArray()
	for reason in context.pause.reasons():
		holds.append(PauseReason.Value.keys()[reason])
	found.append(PackedStringArray(["pause holds", ", ".join(holds) if not holds.is_empty() else "none"]))
	found.append(PackedStringArray(["frame cap", str(Engine.max_fps)]))
	found.append(PackedStringArray(["active faults", _faults()]))
	return found


static func text(context: DevContext) -> String:
	var lines := PackedStringArray(["Raft Together report"])
	for fact in facts(context):
		lines.append("%s: %s" % [fact[0], fact[1]])
	return "\n".join(lines) + "\n"


## Writes one report file and returns where, or an empty string when it could not.
static func write(context: DevContext, stamp: int) -> String:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var path := "%s/report-%d.txt" % [FOLDER, stamp]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(text(context))
	file.close()
	return path


static func _faults() -> String:
	if not FileAccess.file_exists(FAULT_FILE):
		return "none"
	var fault := FileAccess.get_file_as_string(FAULT_FILE).strip_edges()
	return fault if not fault.is_empty() else "none"
