extends "res://tests/test_case.gd"
## The save record, the load table and the files (U-12 to U-16 and U-18).

const MemorySaveStore := preload("res://tests/support/memory_save_store.gd")
const ManualClock := preload("res://tests/support/manual_clock.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")


## The real store, stopped after a number of disk steps: what a kill leaves behind.
class KilledStore extends FileSaveStore:
	var steps_left := 99

	func _put(path: String, data: PackedByteArray) -> bool:
		steps_left -= 1
		if steps_left >= 0:
			return super(path, data)
		# half a file, as when the process dies while writing
		super(path, data.slice(0, data.size() / 2))
		return false

	func _move(from: String, to: String) -> bool:
		steps_left -= 1
		return super(from, to) if steps_left >= 0 else false


var _serializer := JsonProfileSerializer.new()
var _clock := ManualClock.new()
var _log := RecordingLog.new()


func _repository(store: ISaveStore, migrator: ProfileMigrator = ProfileMigrator.new(),
		events: AppEvents = null) -> ProfileRepository:
	return ProfileRepository.new(store, _serializer, migrator, _clock,
		events if events != null else AppEvents.new(_log), _log)


func _result(level: String, won: bool, seconds: float, id: int = 1) -> RunResult:
	var result := RunResult.new()
	var bytes := PackedByteArray()
	bytes.resize(16)
	bytes.encode_u32(0, id)
	result.run_id = RunId.new(bytes)
	result.level_id = level
	result.outcome = RunOutcome.Value.WON if won else RunOutcome.Value.LOST
	result.seconds = seconds
	return result


func _bytes(payload: Dictionary, version: int = 1) -> PackedByteArray:
	return _serializer.encode(version, 0.0, payload)


func _won(times: int) -> Dictionary:
	return {"levels": {"a": {"completed": true, "bestTimeMs": 5, "attempts": times}}}


func _attempts(repository: ProfileRepository) -> int:
	var record := repository.current.find_level("a")
	return record.attempts if record != null else 0


func _folder(name: String) -> String:
	var folder := "user://test-saves/" + name
	var store := FileSaveStore.new(folder, _clock)
	store.delete_all()
	DirAccess.make_dir_recursive_absolute(folder)
	return folder


func test_values_of_the_wrong_type_are_not_errors() -> void:
	var odd := "{\"schemaVersion\":1,\"checksum\":5,\"payload\":\"{}\"}".to_utf8_buffer()
	check(_serializer.try_decode(odd) == null, "a number for a checksum is damage")
	var store := MemorySaveStore.new()
	store.files[ISaveStore.File.PRIMARY] = _bytes({"levels": {"a": {"completed": "yes", "attempts": "many",
		"bestTimeMs": []}}, "milestones": 4, "cosmetics": {"selected": {"hat": 2}}})
	var repository := _repository(store)
	equal(repository.load_profile(), ProfileStatus.Value.HEALTHY, "loaded")
	var record := repository.current.find_level("a")
	equal([record.completed, record.attempts, record.best_time_ms], [false, 0, -1], "defaults")
	equal(repository.current.selected_cosmetic("hat"), "", "no choice")
	check(repository.apply_run_result(_result("a", true, 1.0)), "can still be counted")


func test_u12_what_is_written_reads_back() -> void:
	var payload := {"levels": {"level.unknown": {"completed": true, "bestTimeMs": 71200, "attempts": 3,
		"newer": [1, 2.5, "é", null]}}, "somethingElse": {"deep": true}}
	var envelope := _serializer.try_decode(_bytes(payload))
	equal(envelope.schema_version, 1, "version")
	equal(envelope.payload, payload, "the same tree, whole numbers still whole")


func test_unknown_fields_survive_being_written_again() -> void:
	var store := MemorySaveStore.new()
	store.files[ISaveStore.File.PRIMARY] = _bytes({"levels": {"level.gone": {"attempts": 2, "extra": 7}}, "mystery": [1]})
	var repository := _repository(store)
	repository.load_profile()
	repository.apply_run_result(_result("a", true, 2.0))
	check(repository.commit(CommitReason.Value.RUN_END), "written")
	var written := _serializer.try_decode(store.files[ISaveStore.File.PRIMARY]).payload
	equal(written.levels["level.gone"], {"attempts": 2, "extra": 7}, "a level this build does not have")
	equal(written.mystery, [1], "a field this build does not know")


func test_u13_damaged_primary_falls_back_to_the_backup() -> void:
	var good := _bytes(_won(4))
	var flipped := good.duplicate()
	flipped[flipped.size() - 8] = flipped[flipped.size() - 8] ^ 1
	var damaged := {"truncated": good.slice(0, good.size() / 2), "empty": PackedByteArray(),
		"bit flipped": flipped, "not json": "hello".to_utf8_buffer(), "missing": null}
	for name: String in damaged:
		var store := MemorySaveStore.new()
		if damaged[name] != null:
			store.files[ISaveStore.File.PRIMARY] = damaged[name]
		store.files[ISaveStore.File.BACKUP] = good
		var repository := _repository(store)
		equal(repository.load_profile(), ProfileStatus.Value.RECOVERED_FROM_BACKUP, name)
		equal(_attempts(repository), 4, name + ": progress kept")
		check(not store.files.has(ISaveStore.File.PRIMARY), name + ": the bad file is out of the way")
		repository.commit(CommitReason.Value.QUIT)
		equal(_repository(store).load_profile(), ProfileStatus.Value.HEALTHY, name + ": not told again")


func test_u14_both_damaged_starts_fresh_and_keeps_the_files() -> void:
	var store := MemorySaveStore.new()
	store.files[ISaveStore.File.PRIMARY] = "x".to_utf8_buffer()
	store.files[ISaveStore.File.BACKUP] = PackedByteArray()
	var repository := _repository(store)
	equal(repository.load_profile(), ProfileStatus.Value.STARTED_FRESH, "status")
	equal(store.quarantined, [ISaveStore.File.PRIMARY, ISaveStore.File.BACKUP], "both set aside")


func test_a_first_start_is_healthy_and_writes_nothing() -> void:
	var store := MemorySaveStore.new()
	var repository := _repository(store)
	equal(repository.load_profile(), ProfileStatus.Value.HEALTHY, "status")
	check(repository.commit(CommitReason.Value.SUSPEND), "nothing to write")
	equal(store.writes, 0, "no write")


func test_u16_newer_schema_is_never_touched() -> void:
	var newer := _bytes(_won(1), 2)
	for primary_is_newer: bool in [true, false]:
		var store := MemorySaveStore.new()
		store.files[ISaveStore.File.PRIMARY] = newer if primary_is_newer else "bad".to_utf8_buffer()
		store.files[ISaveStore.File.BACKUP] = _bytes(_won(9)) if primary_is_newer else newer
		var before := store.files.duplicate()
		var repository := _repository(store)
		equal(repository.load_profile(), ProfileStatus.Value.READ_ONLY, "status")
		repository.apply_run_result(_result("a", true, 1.0))
		check(not repository.commit(CommitReason.Value.RUN_END), "refused")
		check(not repository.reset(), "reset refused")
		equal(_attempts(repository), 1, "play goes on in memory")
		equal(store.files, before, "files exactly as found")


func test_u16_unreadable_storage_is_not_damage() -> void:
	var store := MemorySaveStore.new()
	store.files[ISaveStore.File.PRIMARY] = _bytes(_won(2))
	store.unreadable = true
	var repository := _repository(store)
	equal(repository.load_profile(), ProfileStatus.Value.UNAVAILABLE, "status")
	repository.mark_milestone("m")
	equal(store.writes + store.quarantined.size(), 0, "nothing written or moved")
	store.unreadable = false
	equal(repository.load_profile(), ProfileStatus.Value.HEALTHY, "a retry succeeds")
	equal(_attempts(repository), 2, "progress there")


func test_u18_a_result_counts_once_and_best_time_only_improves() -> void:
	var repository := _repository(MemorySaveStore.new())
	repository.load_profile()
	check(repository.apply_run_result(_result("a", false, 9.0, 1)), "first")
	check(not repository.apply_run_result(_result("a", false, 9.0, 1)), "the same run again")
	equal(repository.current.find_level("a").best_time_ms, -1, "a loss has no time")
	repository.apply_run_result(_result("a", true, 30.0, 2))
	repository.apply_run_result(_result("a", true, 20.5, 3))
	repository.apply_run_result(_result("a", true, 25.0, 4))
	repository.apply_run_result(_result("a", false, 1.0, 5))
	var record := repository.current.find_level("a")
	equal([record.attempts, record.best_time_ms, record.completed], [5, 20500, true], "record")
	for id in range(10, 50):
		repository.apply_run_result(_result("b", true, 1.0, id))
	repository.commit(CommitReason.Value.RUN_END)
	equal(repository.current.find_level("b").attempts, 40, "all counted")


func test_failed_writes_keep_the_changes_and_are_announced() -> void:
	var store := MemorySaveStore.new()
	var events := AppEvents.new(_log)
	var told: Array = []
	var watch := events.profile_saved.subscribe(func(info: ProfileSavedInfo) -> void:
		told.append([info.success, info.reason]))
	var repository := _repository(store, ProfileMigrator.new(), events)
	repository.load_profile()
	store.unwritable = true
	repository.apply_run_result(_result("a", true, 1.0))
	for attempt in 3:
		check(not repository.commit(CommitReason.Value.RUN_END), "fails")
	equal(repository.failed_in_a_row, 3, "counted")
	check(repository.has_changes(), "still to be written")
	store.unwritable = false
	check(repository.commit(CommitReason.Value.SUSPEND), "the next commit point")
	equal(repository.failed_in_a_row, 0, "reset")
	equal(told.back(), [true, CommitReason.Value.SUSPEND], "published with the reason")
	equal(told.size(), 4, "once per attempt")
	watch.dispose()


func test_milestones_are_written_at_once_and_choices_at_the_next_point() -> void:
	var store := MemorySaveStore.new()
	var repository := _repository(store)
	repository.load_profile()
	repository.select_cosmetic("hat", "red")
	equal(store.writes, 0, "a choice waits")
	repository.mark_milestone("first")
	equal(store.writes, 1, "a milestone does not")
	var again := _repository(store)
	again.load_profile()
	equal([again.current.has_milestone("first"), again.current.selected_cosmetic("hat")], [true, "red"], "kept")


func test_reset_does_not_come_back() -> void:
	var folder := _folder("reset")
	var repository := _repository(FileSaveStore.new(folder, _clock))
	repository.load_profile()
	for id in 3:
		repository.apply_run_result(_result("a", true, 1.0, id))
		repository.commit(CommitReason.Value.RUN_END)
	check(repository.reset(), "reset")
	var again := _repository(FileSaveStore.new(folder, _clock))
	equal(again.load_profile(), ProfileStatus.Value.HEALTHY, "status")
	equal(_attempts(again), 0, "gone")
	check(not FileAccess.file_exists(folder + "/profile.bak"), "no backup of the old progress")


func test_u15_a_kill_at_any_step_leaves_the_old_or_the_new() -> void:
	# step 3 is past the last disk step, so the write completes
	for steps in 4:
		var folder := _folder("kill%d" % steps)
		var store := KilledStore.new(folder, _clock)
		var repository := _repository(store)
		repository.load_profile()
		for id in 2:
			repository.apply_run_result(_result("a", true, 1.0, id))
			repository.commit(CommitReason.Value.RUN_END)
		store.steps_left = steps
		repository.apply_run_result(_result("a", true, 1.0, 2))
		repository.commit(CommitReason.Value.RUN_END)
		var again := _repository(FileSaveStore.new(folder, _clock))
		var status := again.load_profile()
		check(status in [ProfileStatus.Value.HEALTHY, ProfileStatus.Value.RECOVERED_FROM_BACKUP],
			"after step %d: %s" % [steps, ProfileStatus.Value.keys()[status]])
		equal(_attempts(again), 3 if steps == 3 else 2, "after step %d" % steps)
		check(not FileAccess.file_exists(folder + "/profile.tmp"), "the leftover is removed")


func test_quarantine_keeps_the_newest_three() -> void:
	var folder := _folder("quarantine")
	var store := FileSaveStore.new(folder, _clock)
	for round in 5:
		var file := FileAccess.open(folder + "/profile.sav", FileAccess.WRITE)
		file.store_string(str(round))
		file.close()
		_clock.advance(1.0)
		check(store.quarantine(ISaveStore.File.PRIMARY), "moved")
	var kept := DirAccess.get_files_at(folder + "/quarantine")
	equal(kept.size(), 3, "three")
	kept.sort()
	equal(FileAccess.get_file_as_string(folder + "/quarantine/" + kept[0]), "2", "the newest")


func test_no_personal_data_in_what_is_written() -> void:
	var store := MemorySaveStore.new()
	var writing := _repository(store)
	writing.load_profile()
	writing.apply_run_result(_result("a", true, 1.0))
	writing.commit(CommitReason.Value.RUN_END)
	var payload := _serializer.try_decode(store.files[ISaveStore.File.PRIMARY]).payload
	equal(payload.keys(), ["appliedRunIds", "cosmetics", "levels", "milestones"], "only these")
