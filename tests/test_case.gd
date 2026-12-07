extends RefCounted
## Base of every test file. Methods whose names start with test_ are run, each on a new instance.

var failures := PackedStringArray()
## Engine or script errors a test causes on purpose. Any other number fails it.
var expected_errors := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [message, expected, actual])
