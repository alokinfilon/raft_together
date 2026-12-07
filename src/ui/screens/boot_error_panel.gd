class_name BootErrorPanel
extends Control
## Baked into the bootstrap scene with literal keys, so it works even if text loading failed.

signal retry_pressed

@onready var retry_button: Button = %RetryButton


func _ready() -> void:
	retry_button.pressed.connect(retry_pressed.emit)
	visible = false
