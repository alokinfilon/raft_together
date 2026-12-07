class_name LoadingOverlay
extends Control
## Covers the screen while loading: blocks touches and swallows the back action.

@onready var _label: KeyLabel = %LoadingLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func bind(texts: ITextSource) -> void:
	_label.bind(texts)


func show_cover() -> void:
	visible = true


func hide_cover() -> void:
	visible = false


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
