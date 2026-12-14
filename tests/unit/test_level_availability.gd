extends "res://tests/test_case.gd"
## Sequential level unlocking in LevelAvailability.

const MemorySaveStore := preload("res://tests/support/memory_save_store.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")


func test_first_level_is_open_and_next_requires_completion() -> void:
	var cat := GameCatalogue.new()
	var l1 := LevelDefinition.new()
	l1.id = "level.one"
	var l2 := LevelDefinition.new()
	l2.id = "level.two"
	cat.levels = [l1, l2]

	var log := RecordingLog.new()
	var repo := ProfileRepository.new(MemorySaveStore.new(), JsonProfileSerializer.new(),
		ProfileMigrator.new(), SystemClock.new(), AppEvents.new(log), log)
	repo.load_profile()

	var avail := LevelAvailability.new()
	avail.configure(cat, repo)
	check(avail.is_open("level.one"), "first level open")
	check(not avail.is_open("level.two"), "second level locked initially")
	check(not avail.is_open("level.missing"), "unknown level closed")

	var result := RunResult.new()
	result.run_id = RunId.new(PackedByteArray([9, 8, 7, 6]))
	result.level_id = "level.one"
	result.outcome = RunOutcome.Value.WON
	result.seconds = 10.0
	repo.apply_run_result(result)
	check(avail.is_open("level.two"), "second level unlocked after completing first")


func test_an_always_open_level_needs_nothing_finished() -> void:
	var cat := GameCatalogue.new()
	var l1 := LevelDefinition.new()
	l1.id = "level.one"
	var demo := LevelDefinition.new()
	demo.id = "level.demo"
	demo.always_open = true
	cat.levels = [l1, demo]
	var log := RecordingLog.new()
	var repo := ProfileRepository.new(MemorySaveStore.new(), JsonProfileSerializer.new(),
		ProfileMigrator.new(), SystemClock.new(), AppEvents.new(log), log)
	repo.load_profile()
	var avail := LevelAvailability.new()
	avail.configure(cat, repo)
	check(avail.is_open("level.demo"), "open with nothing finished")
