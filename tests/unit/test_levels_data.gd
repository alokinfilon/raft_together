extends "res://tests/test_case.gd"
## The catalogue, the content provider and the level validator.

const LevelRules := preload("res://tools/checks/level_rules.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")
const GAME := "res://data/catalogue/game_catalogue.tres"
const TICK := 0.02


func test_every_listed_level_is_valid() -> void:
	for path: String in [GAME, FIXTURES]:
		var catalogue := load(path) as GameCatalogue
		check(catalogue.levels.size() >= 2, "two levels in " + path)
		equal(LevelRules.catalogue_problems(catalogue, TICK), PackedStringArray(), path)


func test_the_game_lists_every_level_file_and_no_fixture() -> void:
	var catalogue := load(GAME) as GameCatalogue
	var listed := catalogue.levels.map(func(l: LevelDefinition) -> String: return l.resource_path)
	for file in DirAccess.get_files_at("res://data/levels"):
		if file.ends_with(".tres"):
			check(listed.has("res://data/levels/" + file), file + " is not in the catalogue")
	for level in catalogue.levels:
		check(not level.id.contains("fixture") and not level.resource_path.contains("tests/"), level.id)
		check(not level.prefab.resource_path.contains("tests/"), level.prefab.resource_path)


func _broken(change: Callable, expected: String) -> void:
	var level := (load(GAME) as GameCatalogue).levels[0].prefab.instantiate() as LevelRoot
	change.call(level)
	var found := LevelRules.root_problems(level, 12.0, TICK)
	check(", ".join(found).contains(expected), "expected '%s', got %s" % [expected, found])
	level.free()


func test_each_kind_of_broken_level_fails() -> void:
	_broken(func(l: LevelRoot) -> void: l.start = null, "no start")
	_broken(func(l: LevelRoot) -> void: l.finish = null, "no finish")
	_broken(func(l: LevelRoot) -> void: l.checkpoints[0] = null, "has a hole")
	_broken(func(l: LevelRoot) -> void: l.checkpoints.remove_at(0), "press Collect")
	_broken(func(l: LevelRoot) -> void: l.checkpoints.reverse(), "is numbered")
	_broken(func(l: LevelRoot) -> void: l.finish.collision_layer = PhysicsLayers.PICKUP, "wrong layer")
	_broken(func(l: LevelRoot) -> void: l.finish.position.z = -5000.0, "finish is outside")
	_broken(func(l: LevelRoot) -> void:
		((l.finish.get_node(^"Shape") as CollisionShape3D).shape as BoxShape3D).size.z = 0.1, "m thick, needs")
	_broken(func(l: LevelRoot) -> void: l.add_child(Camera3D.new()), "does not belong")
	_broken(func(l: LevelRoot) -> void:
		var hazard := HazardComponent.new()
		hazard.collision_layer = PhysicsLayers.HAZARD
		hazard.collision_mask = PhysicsLayers.RAFT
		var holder := CollisionShape3D.new()
		holder.shape = BoxShape3D.new()
		hazard.add_child(holder)
		l.add_child(hazard)
		l.hazards.append(hazard), "covers the start")
	# the validator changed nothing in the shared prefab
	equal(LevelRules.catalogue_problems(load(GAME), TICK), PackedStringArray(), "still valid")
	var plain := Node3D.new()
	equal(LevelRules.root_problems(plain, 12.0, TICK).size(), 1, "not a level")
	plain.free()


func test_a_checkpoint_outside_the_bounds_is_refused() -> void:
	var level := (load(GAME) as GameCatalogue).levels[0].prefab.instantiate() as LevelRoot
	level.checkpoints[0].position.x += 500.0
	var found := LevelRules.root_problems(level, 12.0, TICK)
	equal(found, PackedStringArray(["Checkpoint1 is outside the play bounds"]), "named")
	level.free()


func test_hazards_and_pickups_need_a_definition_the_catalogue_knows() -> void:
	var obstacle := load("res://tests/fixtures/levels/test_catalogue.tres") as GameCatalogue
	var level := obstacle.level(OBSTACLE).prefab.instantiate() as LevelRoot
	level.hazards[0].definition = null
	level.pickups[0].collision_layer = PhysicsLayers.HAZARD
	var found := ", ".join(LevelRules.root_problems(level, 12.0, TICK))
	check(found.contains("has no definition") and found.contains("wrong layer"), found)
	level.free()
	var unlisted := obstacle.duplicate() as GameCatalogue
	unlisted.pickups = [] as Array[PickupDefinition]
	check(", ".join(LevelRules.catalogue_problems(unlisted, TICK)).contains("not in the catalogue"), "unlisted")
	var hazard := HazardDefinition.new()
	hazard.id = "hazard.test.bad"
	for bad: float in [5.0, NAN]:
		hazard.energy_delta = bad
		equal(hazard.problems().size(), 1, "hazard %s" % bad)
	var pickup := PickupDefinition.new()
	pickup.id = "pickup.test.bad"
	for bad: float in [0.0, -1.0, INF]:
		pickup.energy_delta = bad
		equal(pickup.problems().size(), 1, "pickup %s" % bad)


func test_ids_and_the_catalogue_are_checked() -> void:
	var catalogue := GameCatalogue.new()
	var a := LevelDefinition.new()
	a.id = "Level One"
	var b := LevelDefinition.new()
	b.id = "level.old"
	catalogue.levels = [a, b, b]
	catalogue.reserved_ids = PackedStringArray(["level.old"])
	equal(a.id_problems().size(), 1, "format")
	check(catalogue.problems().size() >= 2, str(catalogue.problems()))
	equal(catalogue.next_id("Level One"), "level.old", "next")
	equal(catalogue.next_id("level.missing"), "", "unknown")


func test_collect_finds_what_the_level_holds() -> void:
	var level := (load(GAME) as GameCatalogue).levels[0].prefab.instantiate() as LevelRoot
	level.checkpoints.clear()
	level.finish = null
	level.collect()
	equal(level.checkpoints.size(), 4, "checkpoints")
	check(level.finish != null and level.start != null and not level.waypoints.is_empty(), "the rest")
	level.free()


func test_the_provider_keeps_its_contract() -> void:
	var log := RecordingLog.new()
	var provider := DirectContentProvider.new(tree.process_frame, log)
	var thing := Resource.new()
	provider.register("a.b", thing)
	provider.register("a.b", Resource.new())
	equal(log.levels.count(ILog.Level.ERROR), 1, "the second registration is logged")
	var lease: ContentLease = await provider.load_async("a.b", CancelFlag.new())
	check(lease.content() == thing, "the first is kept")
	lease.dispose()
	lease.dispose()
	check(lease.content() == null, "gone after dispose")
	check(await provider.load_async("a.missing", CancelFlag.new()) == null, "unknown id")
	var cancelled := CancelFlag.new()
	cancelled.cancel()
	check(await provider.load_async("a.b", cancelled) == null, "cancelled")


func test_a_spawner_needs_room_for_all_it_has_alive_and_may_not_grow() -> void:
	var obstacle := load("res://tests/fixtures/levels/test_catalogue.tres") as GameCatalogue
	var level := obstacle.level(OBSTACLE).prefab.instantiate() as LevelRoot
	level.spawners[0].max_live = 1
	check(", ".join(LevelRules.root_problems(level, 12.0, TICK)).contains("less than the 2"), "too small")
	level.spawners[0].max_live = 2
	level.spawners[0].overflow = ActorPool.Overflow.GROW_AND_LOG
	check(", ".join(LevelRules.root_problems(level, 12.0, TICK)).contains("may not grow"), "growing")
	var unseen := level.spawners[0].actor.instantiate()
	var zone := ActorPool.zone_of(unseen)
	zone.collision_layer = 0
	for child in zone.get_children():
		if child is CollisionShape3D:
			zone.remove_child(child)
			child.free()
	var packed := PackedScene.new()
	packed.pack(unseen)
	unseen.free()
	level.spawners[0].actor = packed
	var found := ", ".join(LevelRules.root_problems(level, 12.0, TICK))
	check(found.contains("prefab is on the wrong layer") and found.contains("prefab has no shape"), found)
	level.spawners[0].actor = null
	check(", ".join(LevelRules.root_problems(level, 12.0, TICK)).contains("needs a prefab"), "no prefab")
	level.free()
