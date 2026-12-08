extends RefCounted
## Writes beside the target and then moves over it, so a kill leaves the old file or the new.


static func replace(path: String, data: PackedByteArray) -> bool:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null or not file.store_buffer(data):
		return false
	file.flush()
	file.close()
	return DirAccess.rename_absolute(temporary, path) == OK
