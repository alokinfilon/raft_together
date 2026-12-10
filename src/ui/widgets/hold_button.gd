class_name HoldButton
extends TouchControl
## Presses an action for as long as its finger stays down.

@export var action: StringName
@export var fill := Color(0.2, 0.68, 0.12)
## Draws a puff of gas on the button.
@export var puff := false


func _pressed_at(_at: Vector2) -> void:
	_send(action, 1.0)


func _released() -> void:
	_send(action, 0.0)


func _draw() -> void:
	var centre := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 * (0.94 if is_held() else 1.0)
	draw_circle(centre + Vector2(0.0, radius * 0.07), radius, Color(0, 0, 0, 0.25))
	draw_circle(centre, radius, Color(0.98, 0.72, 0.12))
	draw_circle(centre, radius * 0.86, fill.darkened(0.2) if is_held() else fill)
	draw_circle(centre - Vector2(0.0, radius * 0.22), radius * 0.56, Color(fill.lightened(0.35), 0.45))
	if not puff:
		return
	var at := centre - Vector2(0.0, radius * 0.14)
	for blob: Vector3 in [Vector3(0.02, -0.14, 0.24), Vector3(0.27, 0.0, 0.19), Vector3(-0.17, 0.04, 0.17),
			Vector3(0.07, 0.11, 0.21)]:
		draw_circle(at + Vector2(blob.x, blob.y) * radius, blob.z * radius, Color.WHITE)
	# the streaks trailing behind it
	for streak: Vector2 in [Vector2(-0.08, 0.02), Vector2(0.1, 0.17), Vector2(0.27, 0.29)]:
		draw_line(at + Vector2(-0.58, streak.y) * radius, at + Vector2(-0.22, streak.x) * radius,
			Color.WHITE, radius * 0.06, true)
