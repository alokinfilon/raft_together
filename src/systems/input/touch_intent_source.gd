class_name TouchIntentSource
extends IIntentSource
## Turns the run actions into intent. The on-screen controls and the keyboard both drive those
## actions. State comes only from events, so a reset cannot be undone by a finger still down.

const STEER_LEFT := &"run_steer_left"
const STEER_RIGHT := &"run_steer_right"
const THRUST := &"run_thrust"
const ACTION := &"run_action"
const ACTIONS: Array[StringName] = [STEER_LEFT, STEER_RIGHT, THRUST, ACTION]

var _left := 0.0
var _right := 0.0
var _held := false
## Remembers a tap shorter than a tick.
var _tapped := false
var _serial := 0


static func is_available() -> bool:
	return ACTIONS.all(func(action: StringName) -> bool: return InputMap.has_action(action))


## accept_presses is false while the game is paused; releases always count.
func feed(event: InputEvent, accept_presses: bool) -> void:
	if event.is_action(THRUST):
		if accept_presses and event.is_action_pressed(THRUST):
			_held = true
			_tapped = true
		elif event.is_action_released(THRUST):
			_held = false
	elif event.is_action(ACTION):
		if accept_presses and event.is_action_pressed(ACTION):
			_serial = (_serial + 1) % 256
	elif event.is_action(STEER_LEFT):
		_left = _strength(event, STEER_LEFT, _left, accept_presses)
	elif event.is_action(STEER_RIGHT):
		_right = _strength(event, STEER_RIGHT, _right, accept_presses)


func sample(_tick: int) -> RaftIntent:
	var intent := RaftIntent.new(InputConditioning.steer(_right - _left), _held or _tapped, _serial)
	_tapped = false
	return intent


func reset() -> void:
	_left = 0.0
	_right = 0.0
	_held = false
	_tapped = false


func _strength(event: InputEvent, action: StringName, current: float, accept_presses: bool) -> float:
	if event.is_action_released(action):
		return 0.0
	if accept_presses and event.is_action_pressed(action):
		return event.get_action_strength(action)
	return current
