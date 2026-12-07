class_name HoldButton
extends TouchControl
## Presses an action for as long as its finger stays down.

@export var action: StringName


func _pressed_at(_at: Vector2) -> void:
	_send(action, 1.0)


func _released() -> void:
	_send(action, 0.0)


func _draw() -> void:
	draw_circle(size / 2.0, minf(size.x, size.y) / 2.0, Color(1, 1, 1, 0.65 if is_held() else 0.3))
