class_name ProfileEnvelope
extends RefCounted
## A decoded save: which schema it is and what it holds.

var schema_version: int
var payload: Dictionary


func _init(version: int, content: Dictionary) -> void:
	schema_version = version
	payload = content
