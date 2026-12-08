class_name ProfileRepository
extends RefCounted
## The only writer of progress: what to do with the files found at start, the commands that
## change progress, and when it is written. Writing is synchronous, so a suspend cannot lose
## what it asked to keep.

## After this many failed writes in a row the player is told.
const TELL_AFTER := 3

var status: ProfileStatus.Value = ProfileStatus.Value.NOT_LOADED
var failed_in_a_row := 0
var current: IReadOnlyProfile:
	get:
		return _profile

var _profile := PlayerProfile.new()
var _dirty := false
var _store: ISaveStore
var _serializer: IProfileSerializer
var _migrator: ProfileMigrator
var _clock: IClock
var _events: AppEvents
var _log: ILog


func _init(store: ISaveStore, serializer: IProfileSerializer, migrator: ProfileMigrator,
		clock: IClock, events: AppEvents, log: ILog) -> void:
	_store = store
	_serializer = serializer
	_migrator = migrator
	_clock = clock
	_events = events
	_log = log


func load_profile() -> ProfileStatus.Value:
	status = _load()
	_log.write(ILog.Category.SAVE, ILog.Level.INFO,
		"Profile: %s" % ProfileStatus.Value.keys()[status])
	return status


func has_changes() -> bool:
	return _dirty


## False when this run was already counted.
func apply_run_result(result: RunResult) -> bool:
	return _changed(_profile.apply_run(result))


## Kept at the next commit point.
func select_cosmetic(slot_id: String, cosmetic_id: String) -> void:
	_changed(_profile.select_cosmetic(slot_id, cosmetic_id))


func mark_milestone(id: String) -> void:
	if _changed(_profile.mark_milestone(id)):
		commit(CommitReason.Value.MILESTONE)


## Writes if there is something to write. False when changes are not on disk.
func commit(reason: CommitReason.Value) -> bool:
	if not _dirty:
		return true
	if not _writable():
		return false
	var started := _clock.since_start()
	var bytes := _serializer.encode(_migrator.current_version, _clock.utc_now(), _profile.snapshot())
	var saved := _store.write_atomic(bytes,
		func(read: PackedByteArray) -> bool: return _serializer.try_decode(read) != null)
	var milliseconds := (_clock.since_start() - started) * 1000.0
	var why: String = CommitReason.Value.keys()[reason]
	if saved:
		_dirty = false
		failed_in_a_row = 0
		_log.write(ILog.Category.SAVE, ILog.Level.INFO,
			"Profile saved (%s) in %.1f ms" % [why, milliseconds])
	else:
		failed_in_a_row += 1
		_log.failure(ILog.Category.SAVE, "profile",
			"not saved (%s), %d in a row" % [why, failed_in_a_row])
	_events.profile_saved.publish(ProfileSavedInfo.new(saved, reason))
	return saved


## Erases progress, the backup included.
func reset() -> bool:
	if not _writable() or not _store.delete_all():
		return false
	_profile = PlayerProfile.new()
	_dirty = true
	return commit(CommitReason.Value.RESET)


func _writable() -> bool:
	return status in [ProfileStatus.Value.HEALTHY, ProfileStatus.Value.RECOVERED_FROM_BACKUP,
		ProfileStatus.Value.STARTED_FRESH]


func _changed(changed: bool) -> bool:
	_dirty = _dirty or changed
	return changed


func _load() -> ProfileStatus.Value:
	_profile = PlayerProfile.new()
	_dirty = false
	_store.discard_unfinished()

	var primary := _store.read(ISaveStore.File.PRIMARY)
	if primary.status == SaveReadResult.Status.IO_ERROR:
		return ProfileStatus.Value.UNAVAILABLE
	var envelope := _decode(primary)
	if envelope != null:
		return _adopt(envelope, ProfileStatus.Value.HEALTHY)

	var backup := _store.read(ISaveStore.File.BACKUP)
	if backup.status == SaveReadResult.Status.IO_ERROR:
		return ProfileStatus.Value.UNAVAILABLE
	envelope = _decode(backup)
	if envelope != null:
		var adopted := _adopt(envelope, ProfileStatus.Value.RECOVERED_FROM_BACKUP)
		if adopted == ProfileStatus.Value.READ_ONLY:
			return adopted
		# the damaged file leaves first, so it can never become the backup
		if not _set_aside(primary, ISaveStore.File.PRIMARY):
			return ProfileStatus.Value.UNAVAILABLE
		_dirty = true  # rewritten at the next commit point, or this is told at every start
		return adopted

	if primary.status == SaveReadResult.Status.MISSING and backup.status == SaveReadResult.Status.MISSING:
		return ProfileStatus.Value.HEALTHY  # the first start
	if not (_set_aside(primary, ISaveStore.File.PRIMARY) and _set_aside(backup, ISaveStore.File.BACKUP)):
		return ProfileStatus.Value.UNAVAILABLE
	_log.failure(ILog.Category.SAVE, "profile", "no readable save; starting fresh")
	return ProfileStatus.Value.STARTED_FRESH


func _decode(read: SaveReadResult) -> ProfileEnvelope:
	return _serializer.try_decode(read.data) if read.status == SaveReadResult.Status.OK else null


## A save from a newer version, or one that cannot be upgraded, is left exactly as it is.
func _adopt(envelope: ProfileEnvelope, then: ProfileStatus.Value) -> ProfileStatus.Value:
	var content: Variant = _migrator.migrate(envelope.payload, envelope.schema_version)
	if content == null:
		_log.failure(ILog.Category.SAVE, "profile",
			"schema %d cannot be used by this version" % envelope.schema_version)
		return ProfileStatus.Value.READ_ONLY
	_profile = PlayerProfile.new(content)
	_dirty = envelope.schema_version != _migrator.current_version
	return then


func _set_aside(read: SaveReadResult, file: ISaveStore.File) -> bool:
	return read.status == SaveReadResult.Status.MISSING or _store.quarantine(file)
