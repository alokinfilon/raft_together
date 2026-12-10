class_name SteeringControl
extends TouchControl
## Two arrow buttons. The finger's side of the middle steers fully that way, and it may slide
## from one to the other without lifting.

## How far from the middle each arrow sits, on a control 400 wide.
const RANGE := 100.0
## Nothing happens this close to the middle.
const DEAD := 8.0
const RIM := Color(0.93, 0.76, 0.5)
const FILL := Color(0.09, 0.47, 0.9)
const SHINE := Color(0.35, 0.68, 1.0)

var value := 0.0


func _pressed_at(at: Vector2) -> void:
	_follow(at)


func _dragged_to(at: Vector2) -> void:
	_follow(at)


func _released() -> void:
	_set_value(0.0)


func _follow(at: Vector2) -> void:
	var from_middle := at.x - get_global_rect().get_center().x
	_set_value(0.0 if absf(from_middle) < DEAD else signf(from_middle))


func _set_value(next: float) -> void:
	if next == value:
		return
	value = next
	_send(&"run_steer_left", maxf(-next, 0.0))
	_send(&"run_steer_right", maxf(next, 0.0))


func _draw() -> void:
	var unit := size.x / 400.0
	for side: float in [-1.0, 1.0]:
		var held := value == side
		var radius := 92.0 * unit * (0.94 if held else 1.0)
		var centre := Vector2(size.x / 2.0 + side * RANGE * unit, size.y - 130.0 * unit)
		draw_circle(centre + Vector2(0.0, 7.0 * unit), radius, Color(0, 0, 0, 0.25))
		draw_circle(centre, radius, RIM)
		draw_circle(centre, radius * 0.86, FILL.darkened(0.2) if held else FILL)
		draw_circle(centre - Vector2(0.0, radius * 0.22), radius * 0.56, Color(SHINE, 0.45))
		var arrow := PackedVector2Array()
		for point: Vector2 in [Vector2(0.55, 0.0), Vector2(0.02, -0.52), Vector2(0.02, -0.22),
				Vector2(-0.52, -0.22), Vector2(-0.52, 0.22), Vector2(0.02, 0.22), Vector2(0.02, 0.52)]:
			arrow.append(centre + Vector2(point.x * side, point.y) * radius)
		draw_colored_polygon(arrow, Color.WHITE)
