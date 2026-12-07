extends RefCounted
## Base of every test file. Methods whose names start with test_ are run, each on a new instance.

var failures := PackedStringArray()
## Engine or script errors a test causes on purpose. Any other number fails it.
var expected_errors := 0
## Set by the runner.
var tree: SceneTree
## Nodes the runner frees after the test.
var spawned: Array[Node] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [message, expected, actual])


func frames(count: int) -> void:
	for index in count:
		await tree.process_frame


## Waits until condition returns true; records a failure after a few seconds.
func until(condition: Callable, what: String) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			failures.append("timed out waiting for " + what)
			return
		await tree.process_frame
