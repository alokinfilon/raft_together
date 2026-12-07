class_name BootStage
extends RefCounted
## One start step: what it does, how long it may take and what to do if it does not succeed.

var name: String
var required: bool
var deadline_seconds: float
## Returns an OpStatus.Value. May await.
var work: Callable
## Receives the failed OpStatus.Value. Optional stages leave a working default here.
var fallback: Callable


func _init(stage_name: String, seconds: float, stage_work: Callable,
		is_required: bool = false, stage_fallback: Callable = Callable()) -> void:
	name = stage_name
	deadline_seconds = seconds
	work = stage_work
	required = is_required
	fallback = stage_fallback
