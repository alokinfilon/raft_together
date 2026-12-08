class_name CheckpointPip
extends Control
## A ring until its checkpoint is passed, then a disc: told apart by shape, not colour.

var filled := false:
	set(value):
		filled = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(36, 36)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if filled:
		draw_circle(size / 2.0, 16.0, Color.WHITE)
	else:
		draw_arc(size / 2.0, 14.0, 0.0, TAU, 24, Color.WHITE, 3.0)
