class_name FileSaveStore
extends ISaveStore
## profile.sav, profile.bak, profile.tmp and quarantine/ in one folder. The engine offers no
## fsync, so this survives the process being killed but a power cut is not covered.

const QUARANTINE_KEPT := 3
const NAMES := {ISaveStore.File.PRIMARY: "profile.sav", ISaveStore.File.BACKUP: "profile.bak"}

var _folder: String
var _clock: IClock


func _init(folder: String, clock: IClock) -> void:
	_folder = folder
	_clock = clock


func discard_unfinished() -> void:
	if FileAccess.file_exists(_temporary()):
		DirAccess.remove_absolute(_temporary())


func read(file: ISaveStore.File) -> SaveReadResult:
	var path := _path(file)
	if not FileAccess.file_exists(path):
		return SaveReadResult.new(SaveReadResult.Status.MISSING)
	var open := FileAccess.open(path, FileAccess.READ)
	if open == null:
		return SaveReadResult.new(SaveReadResult.Status.IO_ERROR)
	var data := open.get_buffer(open.get_length())
	if data.size() != open.get_length():
		return SaveReadResult.new(SaveReadResult.Status.IO_ERROR)
	return SaveReadResult.new(SaveReadResult.Status.OK, data)


func write_atomic(data: PackedByteArray, verify: Callable) -> bool:
	DirAccess.make_dir_recursive_absolute(_folder)
	if not _put(_temporary(), data):
		return false
	var written := FileAccess.get_file_as_bytes(_temporary())
	if written != data or not verify.call(written):
		return false
	var primary := _path(ISaveStore.File.PRIMARY)
	# a kill between these two moves leaves the backup, which loading falls back to
	if FileAccess.file_exists(primary) and not _move(primary, _path(ISaveStore.File.BACKUP)):
		return false
	return _move(_temporary(), primary)


func quarantine(file: ISaveStore.File) -> bool:
	var path := _path(file)
	if not FileAccess.file_exists(path):
		return true
	var aside := _folder.path_join("quarantine")
	DirAccess.make_dir_recursive_absolute(aside)
	var target := aside.path_join("profile-%014d.%s" % [int(_clock.utc_now() * 1000.0), path.get_extension()])
	if not _move(path, target):
		return false
	var kept := DirAccess.get_files_at(aside)
	kept.sort()
	for index in kept.size() - QUARANTINE_KEPT:
		DirAccess.remove_absolute(aside.path_join(kept[index]))
	return true


func delete_all() -> bool:
	var paths := PackedStringArray([_temporary(), _path(ISaveStore.File.BACKUP),
		_path(ISaveStore.File.PRIMARY)])
	var aside := _folder.path_join("quarantine")
	if DirAccess.dir_exists_absolute(aside):  # listing a missing folder is an engine error
		for name in DirAccess.get_files_at(aside):
			paths.append(aside.path_join(name))
	for path in paths:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return false
	return true


func _path(file: ISaveStore.File) -> String:
	return _folder.path_join(NAMES[file])


func _temporary() -> String:
	return _folder.path_join("profile.tmp")


## The two steps that change the disk, apart so tests can stop a write between any of them.
func _put(path: String, data: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or not file.store_buffer(data):
		return false
	file.flush()
	file.close()
	return true


func _move(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(from, to) == OK
