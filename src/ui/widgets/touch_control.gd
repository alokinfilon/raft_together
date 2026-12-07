class_name TouchControl
extends Control
## An on-screen control that belongs to one finger at a time. It reports through the input
## actions, like a key would, and never talks to the game.

var _finger := -1
var _active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Inactive controls let go of their finger, so nothing stays held under a menu.
func set_active(active: bool) -> void:
	_active = active
	if not active:
		_let_go()


func is_held() -> bool:
	return _finger != -1


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if not touch.pressed:
			if touch.index == _finger:
				_let_go()
		elif _active and _finger == -1 and is_visible_in_tree() and get_global_rect().has_point(touch.position):
			_finger = touch.index
			_pressed_at(touch.position)
			queue_redraw()
		return
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == _finger:
		_dragged_to(drag.position)
		queue_redraw()


func _let_go() -> void:
	if _finger == -1:
		return
	_finger = -1
	_released()
	queue_redraw()


func _pressed_at(_at: Vector2) -> void:
	pass


func _dragged_to(_at: Vector2) -> void:
	pass


func _released() -> void:
	pass


func _send(action: StringName, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = strength > 0.0
	event.strength = strength
	Input.parse_input_event(event)
