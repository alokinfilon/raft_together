extends "res://tests/test_case.gd"
## Upgrading saved records (U-17). Stored sample saves are never edited once released.

const MemorySaveStore := preload("res://tests/support/memory_save_store.gd")
const ManualClock := preload("res://tests/support/manual_clock.gd")
const RecordingLog := preload("res://tests/support/recording_log.gd")

const SAMPLES := "res://tests/fixtures/saves/"


class Rename extends IProfileMigration:
	var from: int
	var old: String
	var new: String

	func _init(version: int, from_key: String, to_key: String) -> void:
		from = version
		old = from_key
		new = to_key

	func from_version() -> int:
		return from

	func apply(input: Dictionary) -> Variant:
		if not input.has(old):
			return null
		input[new] = input[old]
		input.erase(old)
		return input


func _load(bytes: PackedByteArray, migrator: ProfileMigrator, store := MemorySaveStore.new()) -> ProfileRepository:
	var log := RecordingLog.new()
	store.files[ISaveStore.File.PRIMARY] = bytes
	var repository := ProfileRepository.new(store, JsonProfileSerializer.new(), migrator,
		ManualClock.new(), AppEvents.new(log), log)
	repository.load_profile()
	return repository


func test_u17_every_stored_save_still_loads() -> void:
	var names := DirAccess.get_files_at(SAMPLES)
	equal(names.size(), ProfileMigrator.CURRENT, "one sample for each version")
	for name in names:
		var store := MemorySaveStore.new()
		var repository := _load(FileAccess.get_file_as_bytes(SAMPLES + name), ProfileMigrator.new(), store)
		equal(repository.status, ProfileStatus.Value.HEALTHY, name)
		var record := repository.current.find_level("level.river.01")
		equal([record.completed, record.best_time_ms, record.attempts], [true, 71200, 3], name + ": the model")
		check(repository.current.has_milestone("sample.milestone"), name + ": milestones")
		# written again and loaded again, it stays the same
		repository.select_cosmetic("sample.slot", "sample.item")
		repository.commit(CommitReason.Value.SUSPEND)
		var first: Dictionary = (repository.current as PlayerProfile).snapshot()
		var again := _load(store.files[ISaveStore.File.PRIMARY], ProfileMigrator.new())
		equal((again.current as PlayerProfile).snapshot(), first, name + ": stable")


func test_steps_run_in_order_and_before_defaults() -> void:
	var steps: Array[IProfileMigration] = [Rename.new(1, "marks", "stamps"), Rename.new(2, "stamps", "milestones")]
	var migrator := ProfileMigrator.new(steps, 3)
	var repository := _load(JsonProfileSerializer.new().encode(1, 0.0, {"marks": ["kept"]}), migrator)
	equal(repository.status, ProfileStatus.Value.HEALTHY, "loaded")
	check(repository.current.has_milestone("kept"), "the default did not replace the migrated value")
	check(repository.has_changes(), "the upgrade is written at the next commit point")


func test_a_chain_with_a_gap_is_refused() -> void:
	var gap: Array[IProfileMigration] = [Rename.new(2, "a", "b")]
	check(not ProfileMigrator.new(gap, 2).valid, "starts at the wrong version")
	check(not ProfileMigrator.new([], 2).valid, "a step is missing")
	check(ProfileMigrator.new().valid, "the real chain")


func test_a_migration_that_fails_leaves_the_files_alone() -> void:
	var steps: Array[IProfileMigration] = [Rename.new(1, "absent", "b")]
	var store := MemorySaveStore.new()
	var bytes := JsonProfileSerializer.new().encode(1, 0.0, {})
	var repository := _load(bytes, ProfileMigrator.new(steps, 2), store)
	equal(repository.status, ProfileStatus.Value.READ_ONLY, "status")
	repository.mark_milestone("m")
	equal([store.files[ISaveStore.File.PRIMARY], store.writes, store.quarantined.size()], [bytes, 0, 0], "untouched")
