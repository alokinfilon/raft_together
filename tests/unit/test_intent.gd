extends "res://tests/test_case.gd"
## The touch source and steering conditioning, fed with events directly.


func _action(name: StringName, strength: float) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = strength > 0.0
	event.strength = strength
	return event


func _key(code: Key, pressed: bool, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	return event


func test_letting_go_of_one_key_keeps_the_other_holding() -> void:
	var source := TouchIntentSource.new()
	for pair: Array in [[KEY_W, KEY_SPACE], [KEY_A, KEY_LEFT]]:
		source.feed(_key(pair[0], true), true)
		source.feed(_key(pair[1], true), true)
		source.feed(_key(pair[1], false), true)
	var intent := source.sample(1)
	check(source.sample(2).thrust and intent.steer < 0.0, "still held")
	source.feed(_key(KEY_W, false), true)
	source.feed(_key(KEY_A, false), true)
	intent = source.sample(3)
	check(not intent.thrust and intent.steer == 0.0, "released")


func test_steering_dead_zone_and_clamp() -> void:
	for row: Array in [[0.0, 0.0], [0.15, 0.0], [-0.1, 0.0], [1.0, 1.0], [3.0, 1.0], [-3.0, -1.0], [0.575, 0.5], [-0.575, -0.5]]:
		var result := InputConditioning.steer(row[0])
		check(is_equal_approx(result, row[1]), "%s gives %s" % [row[0], result])


func test_a_tap_shorter_than_a_tick_is_sampled_once() -> void:
	var source := TouchIntentSource.new()
	source.feed(_action(&"run_thrust", 1.0), true)
	source.feed(_action(&"run_thrust", 0.0), true)
	check(source.sample(1).thrust, "the tap is seen")
	check(not source.sample(2).thrust, "only once")


func test_held_thrust_stays_until_released() -> void:
	var source := TouchIntentSource.new()
	source.feed(_action(&"run_thrust", 1.0), true)
	check(source.sample(1).thrust and source.sample(2).thrust, "held")
	source.feed(_action(&"run_thrust", 0.0), true)
	check(not source.sample(3).thrust, "released")


func test_one_action_press_changes_the_serial_once() -> void:
	var source := TouchIntentSource.new()
	var before := source.sample(1).action_serial
	source.feed(_action(&"run_action", 1.0), true)
	source.feed(_action(&"run_action", 0.0), true)
	var seen := before
	var fired := 0
	for tick in 8:
		var serial := source.sample(tick + 2).action_serial
		if serial != seen:
			fired += 1
			seen = serial
	equal(fired, 1, "one action however many ticks follow")


func test_the_serial_wraps_and_still_reads_as_one_change() -> void:
	var source := TouchIntentSource.new()
	for press in 255:
		source.feed(_action(&"run_action", 1.0), true)
	equal(source.sample(1).action_serial, 255, "at the top")
	source.feed(_action(&"run_action", 1.0), true)
	equal(source.sample(2).action_serial, 0, "wrapped")


func test_reset_is_neutral_until_new_input_and_keeps_the_serial() -> void:
	var source := TouchIntentSource.new()
	source.feed(_action(&"run_thrust", 1.0), true)
	source.feed(_action(&"run_steer_right", 1.0), true)
	source.feed(_action(&"run_action", 1.0), true)
	source.reset()
	var after := source.sample(1)
	check(not after.thrust and after.steer == 0.0, "neutral")
	equal(after.action_serial, 1, "serial kept")
	source.feed(_key(KEY_SPACE, true, true), true)
	check(not source.sample(2).thrust, "a key still held repeats and does not count")
	source.feed(_key(KEY_SPACE, true), true)
	check(source.sample(3).thrust, "a new press does")


func test_presses_while_paused_are_ignored_but_releases_count() -> void:
	var source := TouchIntentSource.new()
	source.feed(_action(&"run_thrust", 1.0), false)
	source.feed(_action(&"run_action", 1.0), false)
	var ignored := source.sample(1)
	check(not ignored.thrust and ignored.action_serial == 0, "ignored")
	source.feed(_action(&"run_thrust", 1.0), true)
	source.sample(2)
	source.feed(_action(&"run_thrust", 0.0), false)
	check(not source.sample(3).thrust, "released")


func test_keys_drive_the_same_actions() -> void:
	check(TouchIntentSource.is_available(), "actions are in the project")
	var source := TouchIntentSource.new()
	source.feed(_key(KEY_D, true), true)
	equal(source.sample(1).steer, 1.0, "right")
	source.feed(_key(KEY_A, true), true)
	equal(source.sample(2).steer, 0.0, "both cancel")
	source.feed(_key(KEY_D, false), true)
	equal(source.sample(3).steer, -1.0, "left")
	source.feed(_key(KEY_W, true), true)
	check(source.sample(4).thrust, "thrust")
