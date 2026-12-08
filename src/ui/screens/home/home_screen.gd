class_name HomeScreen
extends ScreenView
## The title screen's nodes. It only reports presses.

signal play_pressed
signal reset_pressed

@onready var title_label: Label = %Title
@onready var play_button: Button = %PlayButton
@onready var reset_button: Button = %ResetButton
@onready var read_only_label: Label = %ReadOnlyLabel


func _ready() -> void:
	play_button.pressed.connect(play_pressed.emit)
	reset_button.pressed.connect(reset_pressed.emit)
	visible = false
