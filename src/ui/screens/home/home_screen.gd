class_name HomeScreen
extends ScreenView
## The title screen's nodes. It only reports presses.

signal play_pressed
signal settings_pressed
signal privacy_pressed

@onready var title_label: Label = %Title
@onready var play_button: Button = %PlayButton
@onready var settings_button: Button = %SettingsButton
@onready var privacy_button: Button = %PrivacyButton
@onready var read_only_label: Label = %ReadOnlyLabel


func _ready() -> void:
	play_button.pressed.connect(play_pressed.emit)
	settings_button.pressed.connect(settings_pressed.emit)
	privacy_button.pressed.connect(privacy_pressed.emit)
	visible = false
