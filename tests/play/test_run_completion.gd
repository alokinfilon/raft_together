extends "res://tests/test_case.gd"
## Whole runs driven to the end. Run four times faster than life: more ticks a second, each
## still 0.02 s long, so the physics is the same.

const BOOTSTRAP := preload("res://scenes/bootstrap.tscn")
const DevAccess := preload("res://src/boot/dev_seam/dev_access.gd")

const SPEED := 4
## Longer than any level should take: 500 s of play.
const TICK_LIMIT := 25000


func _faster(on: bool) -> void:
	Engine.physics_ticks_per_second = 50 * SPEED if on else 50
	Engine.time_scale = float(SPEED) if on else 1.0
	Engine.max_physics_steps_per_frame = 5 * SPEED if on else 5


func _start(bot: BotIntentSource, fixtures: bool) -> AppRoot:
	var app := BOOTSTRAP.instantiate() as AppRoot
	var dev := app.dev as DevAccess
	if fixtures:
		use_fixtures(app)
	else:
		use_memory_saves(app)
	dev.wrap(&"intent_source", func(_real: IIntentSource) -> IIntentSource: return bot)
	spawned.append(app)
	tree.root.add_child(app)
	await until(func() -> bool: return app.flow.state == AppState.Value.MENU, "the menu")
	return app


## Plays the loaded run until it ends. Empty when it was won, else what went wrong.
func _finish(app: AppRoot, bot: BotIntentSource, limit: int = TICK_LIMIT) -> String:
	time_limit_msec = maxi(time_limit_msec, 180000)
	var run := app.scenes.current_run
	_faster(true)
	while run.phase != RunPhase.Value.WON and run.phase != RunPhase.Value.LOST and run.ticker.tick < limit:
		await tree.physics_frame
	_faster(false)
	if run.phase == RunPhase.Value.WON:
		return ""
	return "%s %s at tick %d, aiming for point %d, raft at %s, hits %d" % [app.scenes.level_id,
		"lost" if run.phase == RunPhase.Value.LOST else "stalled", run.ticker.tick, bot.next,
		run.motor.global_position, run.referee.hit_count]


func test_g02_a_run_from_start_to_win_gives_one_result() -> void:
	var bot := BotIntentSource.new()
	var app: AppRoot = await _start(bot, true)
	await app.flow.play_level_async(FLAT)
	var run := app.scenes.current_run
	var phases: Array = [run.phase]
	var results: Array = []
	run.bag.add(run.events.phase_changed.subscribe(func(c: PhaseChange) -> void: phases.append(c.to)))
	run.bag.add(run.events.run_finished.subscribe(func(r: RunResult) -> void: results.append(r)))
	equal(await _finish(app, bot), "", "finished")
	for index in 10:
		await tree.physics_frame
	equal(phases, [RunPhase.Value.COUNTDOWN, RunPhase.Value.ACTIVE, RunPhase.Value.WON], "in order")
	equal(results.size(), 1, "one result")
	check(app.router.holds(ScreenId.Value.RESULT) and app.result_view.title_label.text == "result.won", "boot has it")


func test_the_bot_finishes_the_obstacle_course() -> void:
	var bot := BotIntentSource.new()
	var app: AppRoot = await _start(bot, true)
	await app.flow.play_level_async(OBSTACLE)
	equal(await _finish(app, bot), "", "finished")
	check(app.scenes.current_run.referee.pickup_count == 1, "it collected the bean on its way")


## A broken level turns the checks red.
func test_the_bot_finishes_every_level_of_the_game() -> void:
	var bot := BotIntentSource.new()
	var app: AppRoot = await _start(bot, false)
	time_limit_msec = 90000 * app.scenes.catalogue.levels.size()
	for level in app.scenes.catalogue.levels:
		equal(await app.flow.play_level_async(level.id), OpStatus.Value.SUCCEEDED, level.id)
		equal(await _finish(app, bot), "", level.id)
		app.router.remove(ScreenId.Value.RESULT)
		await app.flow.go_home_async()


func test_a_blocked_course_fails_with_a_readable_message() -> void:
	var bot := BotIntentSource.new()
	var app: AppRoot = await _start(bot, true)
	await app.flow.play_level_async(FLAT)
	var wall := StaticBody3D.new()
	wall.collision_layer = PhysicsLayers.ENVIRONMENT
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 3, 1)
	holder.shape = box
	wall.add_child(holder)
	wall.position = Vector3(0, 1, -12)
	app.scenes.current_run.level.add_child(wall)
	var message: String = await _finish(app, bot, 600)
	check(message.contains("stalled at tick") and message.contains("raft at"), message)


func test_an_unbound_bot_does_nothing() -> void:
	var bot := BotIntentSource.new()
	var intent := bot.sample(1)
	check(intent.steer == 0.0 and not intent.thrust, "neutral")
