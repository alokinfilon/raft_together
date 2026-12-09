class_name SettingsScreen
extends ScreenView
## Settings screen controls. It only shows values and reports changes.

signal back_pressed
signal mute_toggled(muted: bool)
signal swap_toggled(swapped: bool)
signal high_fps_toggled(enabled: bool)
signal scale_changed(value: float)
signal reset_pressed

@onready var title_label: Label = %Title
@onready var back_button: Button = %BackButton
@onready var mute_check: CheckButton = %MuteCheck
@onready var swap_check: CheckButton = %SwapCheck
@onready var high_fps_check: CheckButton = %HighFpsCheck
@onready var scale_label: Label = %ScaleLabel
@onready var scale_slider: HSlider = %ScaleSlider
@onready var reset_button: Button = %ResetButton
@onready var read_only_label: Label = %ReadOnlyLabel


func _ready() -> void:
	back_button.pressed.connect(back_pressed.emit)
	mute_check.toggled.connect(mute_toggled.emit)
	swap_check.toggled.connect(swap_toggled.emit)
	high_fps_check.toggled.connect(high_fps_toggled.emit)
	scale_slider.value_changed.connect(scale_changed.emit)
	reset_button.pressed.connect(reset_pressed.emit)
	visible = false
