class_name SaveReadResult
extends RefCounted
## One file as read. An IO error is not damage: nothing may be moved or overwritten for it.

enum Status { OK, MISSING, IO_ERROR }

var status: Status
var data: PackedByteArray


func _init(read_status: Status, bytes := PackedByteArray()) -> void:
	status = read_status
	data = bytes
