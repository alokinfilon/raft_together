class_name PrivacyScreen
extends ScreenView
## Offline privacy summary and consent state view.

signal back_pressed

@onready var title_label: Label = %Title
@onready var back_button: Button = %BackButton
@onready var body_label: Label = %BodyLabel
@onready var analytics_label: Label = %AnalyticsLabel
@onready var crash_label: Label = %CrashLabel


func _ready() -> void:
	back_button.pressed.connect(back_pressed.emit)
	visible = false
