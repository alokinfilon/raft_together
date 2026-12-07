class_name ComposeResult
extends RefCounted

var status: OpStatus.Value
## Null unless status is SUCCEEDED.
var scope: RunScope
var error: String


func _init(outcome: OpStatus.Value, run: RunScope = null, detail: String = "") -> void:
	status = outcome
	scope = run
	error = detail
