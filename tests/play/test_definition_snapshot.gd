extends "res://tests/test_case.gd"
## A run reads definitions and never writes them.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const ContentRules := preload("res://tools/checks/content_rules.gd")


func _snapshot() -> Array:
	var all: Array = []
	all.append_array(ContentRules.definitions("res://data"))
	all.append(load("res://data/catalogue/game_catalogue.tres"))
	var values: Array = []
	for one: Resource in all:
		for property: Dictionary in one.get_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE:
				var value: Variant = one.get(property.name)
				values.append([one.resource_path, property.name,
					value.duplicate() if value is Array else value])
	return values


func test_playing_changes_no_definition() -> void:
	time_limit_msec = 30000
	var before := _snapshot()
	var app := BOOTSTRAP.instantiate() as AppRoot
	use_memory_saves(app)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	await app.flow.play_level_async(app.scenes.catalogue.first_id())
	var run := app.scenes.current_run
	await until(func() -> bool: return run.phase == RunPhase.Value.ACTIVE, "active")
	run.contacts.report(ContactReport.new(ContactKind.Value.HAZARD, 700, -10.0))
	await frames(10)
	await until(func() -> bool: return run.phase == RunPhase.Value.ACTIVE, "recovered")
	run.referee.force(RunOutcome.Value.LOST)
	await until(func() -> bool: return app.router.holds(ScreenId.Value.RESULT), "the result")
	await app.flow.retry_async()
	await app.flow.go_home_async()
	equal(_snapshot(), before, "unchanged")
