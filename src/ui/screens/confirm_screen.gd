class_name ConfirmScreen
extends ScreenView
## A question with Yes and No. It blocks what is under it.

signal yes_pressed
signal no_pressed

@onready var message_label: Label = %MessageLabel
@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton


func _ready() -> void:
	yes_button.pressed.connect(yes_pressed.emit)
	no_button.pressed.connect(no_pressed.emit)
