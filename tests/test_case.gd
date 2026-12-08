extends RefCounted
## Base of every test file. Methods whose names start with test_ are run, each on a new instance.

## Levels made for tests, never shipped.
const FIXTURES := "res://tests/fixtures/levels/test_catalogue.tres"
const FLAT := "level.fixture.flat"
const OBSTACLE := "level.fixture.obstacle"

var failures := PackedStringArray()
## How long the runner waits for one test. A test that drives whole levels raises it.
var time_limit_msec := 15000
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


## Gives an app that has not entered the tree its own copy of the test levels.
func use_fixtures(app: AppRoot, tuning_changes: Dictionary = {}) -> void:
	app.dev.call(&"wrap", &"catalogue", func(_real: GameCatalogue) -> GameCatalogue:
		var catalogue := (load(FIXTURES) as GameCatalogue).duplicate() as GameCatalogue
		var levels: Array[LevelDefinition] = []
		for shared in catalogue.levels:
			var level := shared.duplicate() as LevelDefinition
			level.tuning = shared.tuning.duplicate()
			level.raft = shared.raft.duplicate()
			for property: StringName in tuning_changes:
				level.tuning.set(property, tuning_changes[property])
			levels.append(level)
		catalogue.levels = levels
		return catalogue)
