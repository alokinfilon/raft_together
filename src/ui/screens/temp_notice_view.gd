class_name TempNoticeView
extends Control
## Temporary: says what happened to the saved progress. Replaced in Phase 16.
## Notices are shown one at a time, and nothing underneath can be pressed meanwhile.

## The keys waiting, the one on screen first.
var pending := PackedStringArray()

var _texts: ITextSource

@onready var message_label: Label = %MessageLabel
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	close_button.pressed.connect(dismiss)


func bind(texts: ITextSource) -> void:
	_texts = texts
	close_button.text = texts.text_for("common.ok")


func show_notice(key: String) -> void:
	if _texts == null or key in pending:
		return
	pending.append(key)
	_present()


func dismiss() -> void:
	if not pending.is_empty():
		pending.remove_at(0)
	_present()


func _present() -> void:
	visible = not pending.is_empty()
	if visible:
		message_label.text = _texts.text_for(pending[0])
