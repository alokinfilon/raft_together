extends Node
## For the kill test (D-04), started with the user argument --commit-stress: counts one
## made-up result and writes the profile, again and again, until the process is killed.
## With --check-save it prints what was loaded and quits.

const STRESS_LEVEL := "level.stress"

var _context: DevContext
var _crypto := Crypto.new()
var _report_only := false


func construct(context: DevContext, report_only: bool) -> void:
	_context = context
	_report_only = report_only
	name = "CommitStressDriver"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _context.flow.state != AppState.Value.MENU:
		return
	var profile := _context.profile
	if _report_only:
		var record := profile.current.find_level(STRESS_LEVEL)
		print("SAVE status=%s attempts=%d" % [ProfileStatus.Value.keys()[profile.status],
			record.attempts if record != null else 0])
		set_process(false)
		get_tree().quit()
		return
	var result := RunResult.new()
	result.run_id = RunId.new(_crypto.generate_random_bytes(16))
	result.level_id = STRESS_LEVEL
	result.outcome = RunOutcome.Value.WON
	result.seconds = 1.0
	profile.apply_run_result(result)
	profile.commit(CommitReason.Value.RUN_END)
