extends CanvasLayer
## Phase, tick, holds, frame cap and the applied intent in a corner while a run exists. Completed in Phase 32.

const REFRESH_SECONDS := 0.25

var text := ""

var _context: DevContext
var _label := Label.new()
var _wait := 0.0


func construct(context: DevContext) -> void:
	_context = context


func _ready() -> void:
	name = "RunStateReadout"
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override(&"font_size", 28)
	add_child(_label)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = REFRESH_SECONDS
	refresh()


func refresh() -> void:
	var run: RunScope = _context.scenes.current_run
	if run == null:
		text = ""
	else:
		var holds := PackedStringArray()
		for reason in _context.pause.reasons():
			holds.append(PauseReason.Value.keys()[reason])
		text = "%s\ntick %d\nholds %s\n%d fps, cap %d" % [RunPhase.Value.keys()[run.phase],
			run.ticker.tick if is_instance_valid(run.ticker) else 0,
			", ".join(holds) if not holds.is_empty() else "none",
			Engine.get_frames_per_second(), _context.policy_cap]
		if is_instance_valid(run.ticker):
			var intent: RaftIntent = run.ticker.applied
			text += "\nsteer %+.2f\nthrust %s\naction %d" % [intent.steer, "ON" if intent.thrust else "off", intent.action_serial]
		if is_instance_valid(run.motor):
			text += "\nspeed %.1f m/s\ngranted %s" % [run.motor.speed(), "ON" if run.motor.granted_thrust else "off"]
	_label.text = text
