class_name TouchIntentSource
extends IIntentSource
## Turns the run actions into intent. The on-screen controls and the keyboard both drive those
## actions. State comes only from events, so a reset cannot be undone by a finger still down.

const STEER_LEFT := &"run_steer_left"
const STEER_RIGHT := &"run_steer_right"
const THRUST := &"run_thrust"
const ACTION := &"run_action"
const ACTIONS: Array[StringName] = [STEER_LEFT, STEER_RIGHT, THRUST, ACTION]

## What is holding each action down: a key, a stick or the screen, with its strength. Two keys
## share an action, and letting go of one must not release the other.
var _down := {STEER_LEFT: {}, STEER_RIGHT: {}, THRUST: {}}
## Remembers a tap shorter than a tick.
var _tapped := false
var _serial := 0


static func is_available() -> bool:
	return ACTIONS.all(func(action: StringName) -> bool: return InputMap.has_action(action))


## accept_presses is false while the game is paused; releases always count.
func feed(event: InputEvent, accept_presses: bool) -> void:
	if event.is_action(THRUST):
		if accept_presses and event.is_action_pressed(THRUST):
			_tapped = true
		_track(event, THRUST, accept_presses)
	elif event.is_action(ACTION):
		if accept_presses and event.is_action_pressed(ACTION):
			_serial = (_serial + 1) % 256
	elif event.is_action(STEER_LEFT):
		_track(event, STEER_LEFT, accept_presses)
	elif event.is_action(STEER_RIGHT):
		_track(event, STEER_RIGHT, accept_presses)


func sample(_tick: int) -> RaftIntent:
	var steer := _strength(STEER_RIGHT) - _strength(STEER_LEFT)
	var thrust := _tapped or not (_down[THRUST] as Dictionary).is_empty()
	var intent := RaftIntent.new(InputConditioning.steer(steer), thrust, _serial)
	_tapped = false
	return intent


func reset() -> void:
	for held: Dictionary in _down.values():
		held.clear()
	_tapped = false


func _track(event: InputEvent, action: StringName, accept_presses: bool) -> void:
	var held: Dictionary = _down[action]
	if event.is_action_released(action):
		held.erase(_origin(event))
	elif accept_presses and event.is_action_pressed(action):
		held[_origin(event)] = event.get_action_strength(action)


func _strength(action: StringName) -> float:
	var strongest := 0.0
	for strength: float in (_down[action] as Dictionary).values():
		strongest = maxf(strongest, strength)
	return strongest


static func _origin(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		return "key %d %d" % [key.physical_keycode, key.keycode]
	var button := event as InputEventJoypadButton
	if button != null:
		return "button %d %d" % [button.device, button.button_index]
	var stick := event as InputEventJoypadMotion
	if stick != null:
		return "stick %d %d" % [stick.device, stick.axis]
	return "screen"
