extends CanvasLayer
## On the menu: erase progress, or choose which start-up message the next start shows.
## Absent from release builds.

const Fault := preload("res://src/boot/dev_seam/faulting_save_store.gd")

var toggle := Button.new()
var column := VBoxContainer.new()

var _context: DevContext
var _actions := {}


func construct(context: DevContext) -> void:
	_context = context


func _ready() -> void:
	name = "SaveCheats"
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	toggle.text = "dev save"
	toggle.add_theme_font_size_override(&"font_size", 28)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	toggle.offset_left = -232.0
	toggle.offset_top = -128.0
	toggle.offset_right = -32.0
	toggle.offset_bottom = -32.0
	toggle.pressed.connect(func() -> void: column.visible = not column.visible)
	add_child(toggle)
	column.visible = false
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	column.offset_left = -532.0
	column.offset_top = -480.0
	column.offset_right = -32.0
	column.offset_bottom = -144.0
	column.alignment = BoxContainer.ALIGNMENT_END
	add_child(column)
	_add("erase progress now", func() -> void: _context.profile.reset())
	_add("next start: restored", Fault.ask_for.bind(Fault.RECOVERED))
	_add("next start: fresh", Fault.ask_for.bind(Fault.FRESH))
	_add("next start: newer", Fault.ask_for.bind(Fault.NEWER))


func _process(_delta: float) -> void:
	visible = _context.flow.state == AppState.Value.MENU


## Does what the named button does.
func press(label: String) -> void:
	(_actions[label] as Callable).call()


func _add(label: String, action: Callable) -> void:
	_actions[label] = action
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(500, 72)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", 28)
	button.pressed.connect(press.bind(label))
	column.add_child(button)
