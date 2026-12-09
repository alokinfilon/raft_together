extends CanvasLayer
## The one door to the development tools on a phone: jump to any level, write a report.
## It holds the game while open. F10 opens it in the editor. Absent from release builds.

const Report := preload("diagnostics_report.gd")

var toggle := Button.new()
var panel := VBoxContainer.new()
var status := Label.new()
var report_button := Button.new()
var level_buttons := {}

var _context: DevContext
var _hold: PauseHold


func construct(context: DevContext) -> void:
	_context = context


func _ready() -> void:
	name = "DebugMenu"
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	toggle.text = "debug"
	toggle.position = Vector2(780, 48)
	toggle.size = Vector2(170, 120)
	toggle.add_theme_font_size_override(&"font_size", 36)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.pressed.connect(toggle_panel)
	add_child(toggle)
	panel.position = Vector2(780, 196)
	panel.visible = false
	add_child(panel)
	report_button.text = "write report"
	report_button.add_theme_font_size_override(&"font_size", 34)
	report_button.pressed.connect(write_report)
	panel.add_child(report_button)
	status.add_theme_font_size_override(&"font_size", 26)
	panel.add_child(status)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F10:
		toggle_panel()


func _exit_tree() -> void:
	_release_hold()


func toggle_panel() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		_fill_levels()
		if _hold == null and _context.pause != null:
			_hold = _context.pause.acquire(PauseReason.Value.DEV_TOOL)
	else:
		_release_hold()


## Writes a report file and shows where.
func write_report() -> String:
	var path := Report.write(_context, Time.get_ticks_msec())
	status.text = path if not path.is_empty() else "report failed"
	return path


## Leaves any run, then starts the level. Locks do not apply: this is the development path.
func jump_to(level_id: String) -> void:
	if panel.visible:
		toggle_panel()
	if _context.scenes.current_run != null:
		await _context.flow.go_home_async()
	await _context.flow.play_level_async(level_id)


## The catalogue is not there when the menu is made, so the buttons are made on each opening.
func _fill_levels() -> void:
	for button: Button in level_buttons.values():
		panel.remove_child(button)
		button.queue_free()
	level_buttons.clear()
	var catalogue := _context.scenes.catalogue
	if catalogue == null:
		return
	for level in catalogue.levels:
		var button := Button.new()
		button.text = "go to " + level.id
		button.add_theme_font_size_override(&"font_size", 34)
		button.pressed.connect(jump_to.bind(level.id))
		panel.add_child(button)
		panel.move_child(button, panel.get_child_count() - 2)
		level_buttons[level.id] = button


func _release_hold() -> void:
	if _hold != null:
		_hold.dispose()
		_hold = null
