class_name PrivacyScreen
extends ScreenView
## Offline privacy summary. Nothing is collected, so there is nothing to switch.

signal back_pressed

@onready var title_label: Label = %Title
@onready var back_button: Button = %BackButton
@onready var body_label: Label = %BodyLabel


func _ready() -> void:
	back_button.pressed.connect(back_pressed.emit)
	visible = false
