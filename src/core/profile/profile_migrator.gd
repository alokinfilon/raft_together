class_name ProfileMigrator
extends RefCounted
## The ordered chain of upgrades. A released version never changes again; a new field or a
## changed meaning raises CURRENT and adds a migration and a stored sample save.

const CURRENT := 1

var current_version: int
## False when the migrations do not run from version 1 to current_version without a gap.
var valid := true

var _steps: Array[IProfileMigration]


func _init(steps: Array[IProfileMigration] = [], version: int = CURRENT) -> void:
	_steps = steps
	current_version = version
	valid = steps.size() == version - 1
	for index in steps.size():
		valid = valid and steps[index] != null and steps[index].from_version() == index + 1


## The tree at the current version, or null when it cannot be brought there.
func migrate(payload: Dictionary, from_version: int) -> Variant:
	if not valid or from_version < 1 or from_version > current_version:
		return null
	var content: Variant = payload.duplicate(true)
	for index in range(from_version - 1, current_version - 1):
		content = _steps[index].apply(content)
		if not content is Dictionary:
			return null
	return content
