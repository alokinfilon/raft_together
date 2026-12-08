class_name NoticeScreen
extends ScreenView
## A message with one button. It blocks what is under it.

signal ok_pressed

@onready var message_label: Label = %MessageLabel
@onready var ok_button: Button = %OkButton


func _ready() -> void:
	ok_button.pressed.connect(ok_pressed.emit)
