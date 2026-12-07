class_name PlaceholderMenuView
extends Control
## Temporary menu and pause button (decision 0003, removed in Phases 15 and 16).
## It only reports presses; boot decides what they mean.

signal play_pressed
signal pause_pressed

var _texts: ITextSource

@onready var play_button: Button = %PlayButton
@onready var pause_button: Button = %PauseButton
@onready var _menu: Control = %Menu
@onready var _title: KeyLabel = %Title
@onready var _message: KeyLabel = %Message


func _ready() -> void:
	play_button.pressed.connect(play_pressed.emit)
	pause_button.pressed.connect(pause_pressed.emit)
	show_nothing()


func bind(texts: ITextSource) -> void:
	_title.bind(texts)
	play_button.text = texts.text_for("menu.play")
	pause_button.text = texts.text_for("hud.pause")
	_texts = texts


## message_key may be empty.
func show_menu(message_key: String = "") -> void:
	_menu.visible = true
	pause_button.visible = false
	_message.text_key = message_key
	_message.visible = not message_key.is_empty()
	if _message.visible and _texts != null:
		_message.bind(_texts)


func show_in_run() -> void:
	_menu.visible = false
	pause_button.visible = true


func show_nothing() -> void:
	_menu.visible = false
	pause_button.visible = false


func is_menu_visible() -> bool:
	return _menu.visible


func message_key() -> String:
	return _message.text_key if _message.visible else ""
