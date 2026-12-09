class_name PrivacyScreen
extends ScreenView
## Offline privacy summary and consent toggles.

signal back_pressed
signal analytics_toggled(allowed: bool)
signal crash_toggled(allowed: bool)

@onready var title_label: Label = %Title
@onready var back_button: Button = %BackButton
@onready var body_label: Label = %BodyLabel
@onready var analytics_check: CheckButton = %AnalyticsCheck
@onready var crash_check: CheckButton = %CrashCheck


func _ready() -> void:
	back_button.pressed.connect(back_pressed.emit)
	analytics_check.toggled.connect(analytics_toggled.emit)
	crash_check.toggled.connect(crash_toggled.emit)
	visible = false
