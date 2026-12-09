extends CanvasLayer
## Buttons that feed the run facts without driving to them.
## Everything goes through the owners' public methods. Absent from release builds.

const OrderProbe := preload("order_probe.gd")

const HIT_ENERGY := -10.0
const PICKUP_ENERGY := 25.0

var toggle := Button.new()
var grid := GridContainer.new()

var _context: DevContext
var _next_entity := 1000
var _actions := {}
var _hold: PauseHold


func construct(context: DevContext) -> void:
	_context = context


func _ready() -> void:
	name = "RunCheats"
	layer = 15  # above the menu, below popups
	process_mode = Node.PROCESS_MODE_ALWAYS
	toggle.text = "dev"
	toggle.position = Vector2(440, 48)
	toggle.size = Vector2(150, 120)
	toggle.add_theme_font_size_override(&"font_size", 36)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.pressed.connect(_on_toggle)
	add_child(toggle)
	grid.columns = 2
	grid.position = Vector2(48, 196)
	grid.visible = false
	add_child(grid)
	_add("win", func(run: RunScope) -> void: run.referee.force(RunOutcome.Value.WON))
	_add("lose", func(run: RunScope) -> void: run.referee.force(RunOutcome.Value.LOST))
	_add("hit", func(run: RunScope) -> void: _report(run, ContactKind.Value.HAZARD, HIT_ENERGY))
	_add("out of bounds", func(run: RunScope) -> void: _report(run, ContactKind.Value.OUT_OF_BOUNDS))
	_add("pickup", func(run: RunScope) -> void: _report(run, ContactKind.Value.PICKUP, PICKUP_ENERGY))
	_add("checkpoint", func(run: RunScope) -> void:
		run.referee.report(ContactReport.new(ContactKind.Value.CHECKPOINT, 0, 0.0, run.referee.checkpoint_index + 1)))
	_add("finish", func(run: RunScope) -> void: _report(run, ContactKind.Value.FINISH))
	_add("energy 0", func(run: RunScope) -> void: run.energy.set_value(0.0))
	_add("order probe", _place_probe)
	_add("hide HUD", func(_run: RunScope) -> void:
		_context.hud.modulate.a = 0.0 if _context.hud.modulate.a > 0.0 else 1.0)


func _process(_delta: float) -> void:
	var in_run := _context.scenes.current_run != null
	visible = in_run
	if not in_run and _hold != null:
		grid.visible = false
		_release_hold()


func _exit_tree() -> void:
	_release_hold()


func _on_toggle() -> void:
	grid.visible = not grid.visible
	if grid.visible:
		if _hold == null and _context != null and _context.pause != null:
			_hold = _context.pause.acquire(PauseReason.Value.DEV_TOOL)
	else:
		_release_hold()


func _release_hold() -> void:
	if _hold != null:
		_hold.dispose()
		_hold = null


## Does what the named button does.
func press(label: String) -> void:
	var run: RunScope = _context.scenes.current_run
	if run != null and not run.is_disposed():
		if grid.visible:
			grid.visible = false
			_release_hold()
		(_actions[label] as Callable).call(run)


func _add(label: String, action: Callable) -> void:
	_actions[label] = action
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(220, 72)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", 28)
	button.pressed.connect(press.bind(label))
	grid.add_child(button)


## 6 m ahead of the raft, under the level so that it leaves with the run.
func _place_probe(run: RunScope) -> void:
	var probe := OrderProbe.new()
	probe.construct(run.ticker, _context.log)
	var ahead := -run.motor.global_transform.basis.z
	run.motor.get_parent().add_child(probe)
	probe.global_position = run.motor.global_position + ahead * 6.0
	probe.global_rotation.y = run.motor.global_rotation.y
	run.own(probe.queue_free)


func _report(run: RunScope, kind: ContactKind.Value, energy: float = 0.0) -> void:
	_next_entity += 1
	run.referee.report(ContactReport.new(kind, _next_entity, energy))
