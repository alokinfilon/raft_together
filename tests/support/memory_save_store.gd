extends ISaveStore
## Save files held in memory, with the faults a test asks for.

var files := {}
var quarantined: Array = []
var writes := 0
var unreadable := false
var unwritable := false


## As on a device where the game has been opened before.
func welcomed() -> ISaveStore:
	var profile := PlayerProfile.new()
	profile.mark_milestone(Milestones.WELCOME_SEEN)
	files[ISaveStore.File.PRIMARY] = JsonProfileSerializer.new().encode(1, 0.0, profile.snapshot())
	return self


func discard_unfinished() -> void:
	pass


func read(file: ISaveStore.File) -> SaveReadResult:
	if unreadable:
		return SaveReadResult.new(SaveReadResult.Status.IO_ERROR)
	if not files.has(file):
		return SaveReadResult.new(SaveReadResult.Status.MISSING)
	return SaveReadResult.new(SaveReadResult.Status.OK, files[file])


func write_atomic(data: PackedByteArray, verify: Callable) -> bool:
	if unwritable or not verify.call(data):
		return false
	if files.has(ISaveStore.File.PRIMARY):
		files[ISaveStore.File.BACKUP] = files[ISaveStore.File.PRIMARY]
	files[ISaveStore.File.PRIMARY] = data
	writes += 1
	return true


func quarantine(file: ISaveStore.File) -> bool:
	if files.has(file):
		quarantined.append(file)
		files.erase(file)
	return true


func delete_all() -> bool:
	files.clear()
	return not unwritable
