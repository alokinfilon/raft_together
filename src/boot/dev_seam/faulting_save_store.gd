extends ISaveStore
## For development: shows one start-up message without touching real progress. Everything it
## reads and writes stays in memory, and the choice holds for one start only.

const PREFERENCE := "user://dev_save_fault.txt"
## What the next start finds.
const RECOVERED := "recovered"
const FRESH := "fresh"
const NEWER := "newer"
const DAMAGED := "damaged"

var _files := {}


## real is only read.
func _init(real: ISaveStore, fault: String, serializer: IProfileSerializer) -> void:
	var good := real.read(ISaveStore.File.PRIMARY)
	var kept := good.data if good.status == SaveReadResult.Status.OK \
		else serializer.encode(1, 0.0, PlayerProfile.new().snapshot())
	match fault:
		RECOVERED:
			_files = {ISaveStore.File.PRIMARY: DAMAGED.to_utf8_buffer(), ISaveStore.File.BACKUP: kept}
		FRESH:
			_files = {ISaveStore.File.PRIMARY: DAMAGED.to_utf8_buffer()}
		NEWER:
			_files = {ISaveStore.File.PRIMARY: serializer.encode(1000, 0.0, {})}


## Asks for a fault at the next start.
static func ask_for(fault: String) -> void:
	var file := FileAccess.open(PREFERENCE, FileAccess.WRITE)
	if file != null:
		file.store_string(fault)


## The fault asked for, once; empty when there is none.
static func take_preference() -> String:
	if not FileAccess.file_exists(PREFERENCE):
		return ""
	var wanted := FileAccess.get_file_as_string(PREFERENCE).strip_edges()
	DirAccess.remove_absolute(PREFERENCE)
	return wanted if wanted in [RECOVERED, FRESH, NEWER] else ""


func discard_unfinished() -> void:
	pass


func read(file: ISaveStore.File) -> SaveReadResult:
	if not _files.has(file):
		return SaveReadResult.new(SaveReadResult.Status.MISSING)
	return SaveReadResult.new(SaveReadResult.Status.OK, _files[file])


func write_atomic(data: PackedByteArray, verify: Callable) -> bool:
	if not verify.call(data):
		return false
	if _files.has(ISaveStore.File.PRIMARY):
		_files[ISaveStore.File.BACKUP] = _files[ISaveStore.File.PRIMARY]
	_files[ISaveStore.File.PRIMARY] = data
	return true


func quarantine(file: ISaveStore.File) -> bool:
	_files.erase(file)
	return true


func delete_all() -> bool:
	_files.clear()
	return true
