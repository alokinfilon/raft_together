class_name SteeringControl
extends TouchControl
## Drag left or right from where the finger landed. Temporary look, replaced in Phase 17.

## How far the finger moves for full steering.
const RANGE := 130.0

var value := 0.0
var _anchor_x := 0.0


func _pressed_at(at: Vector2) -> void:
	_anchor_x = at.x
	_set_value(0.0)


func _dragged_to(at: Vector2) -> void:
	_set_value(clampf((at.x - _anchor_x) / RANGE, -1.0, 1.0))


func _released() -> void:
	_set_value(0.0)


func _set_value(next: float) -> void:
	if next == value:
		return
	value = next
	_send(&"run_steer_left", maxf(-next, 0.0))
	_send(&"run_steer_right", maxf(next, 0.0))


func _draw() -> void:
	var centre := size / 2.0
	draw_circle(centre, RANGE, Color(1, 1, 1, 0.25))
	draw_circle(centre + Vector2(value * RANGE, 0.0), 70.0, Color(1, 1, 1, 0.65))
