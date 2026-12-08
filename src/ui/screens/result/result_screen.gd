class_name ResultScreen
extends ScreenView
## How the run ended.

signal retry_pressed
signal next_pressed
signal home_pressed

@onready var title_label: Label = %TitleLabel
@onready var line_label: Label = %LineLabel
@onready var detail_label: Label = %DetailLabel
@onready var saved_label: Label = %SavedLabel
@onready var next_button: Button = %NextButton
@onready var retry_button: Button = %RetryButton
@onready var home_button: Button = %HomeButton


func _ready() -> void:
	next_button.pressed.connect(next_pressed.emit)
	retry_button.pressed.connect(retry_pressed.emit)
	home_button.pressed.connect(home_pressed.emit)
