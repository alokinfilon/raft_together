class_name ContentDefinition
extends Resource
## Anything the game can ask for by id. Ids are stable: saves and logs refer to them.

## Kind first, then lower case words or numbers joined by dots, for example level.river.01
const ID_PATTERN := "^[a-z]+(\\.[a-z0-9]+)+$"

@export var id := ""


## The word every id of this type starts with.
func kind() -> String:
	return ""


func id_problems() -> PackedStringArray:
	var found := PackedStringArray()
	if RegEx.create_from_string(ID_PATTERN).search(id) == null:
		found.append("id '%s' is not lower case words joined by dots" % id)
	elif not kind().is_empty() and id.get_slice(".", 0) != kind():
		found.append("id '%s' must start with '%s.'" % [id, kind()])
	return found


## Empty when the definition can be used.
func problems() -> PackedStringArray:
	return id_problems()
