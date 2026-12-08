class_name PlaceholderMenuView
extends ScreenView
## Temporary menu, replaced in Phase 16. It only reports presses.

signal play_pressed

var _texts: ITextSource

@onready var play_button: Button = %PlayButton
@onready var _title: Label = %Title
@onready var _message: Label = %Message


func _ready() -> void:
	play_button.pressed.connect(play_pressed.emit)
	visible = false


func bind(texts: ITextSource) -> void:
	_texts = texts
	_title.text = texts.text_for("menu.title")
	play_button.text = texts.text_for("menu.play")


## message_key may be empty.
func show_message(message_key: String) -> void:
	_message.set_meta(&"key", message_key)
	_message.visible = not message_key.is_empty()
	if _message.visible and _texts != null:
		_message.text = _texts.text_for(message_key)


func is_menu_visible() -> bool:
	return visible


func message_key() -> String:
	return _message.get_meta(&"key", "") if _message.visible else ""
