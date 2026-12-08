class_name ContentDefinition
extends Resource
## Anything the game can ask for by id. Ids are stable: saves and logs refer to them.

## Lower case words joined by dots, for example level.greybox.01
const ID_PATTERN := "^[a-z]+(\\.[a-z0-9_]+)+$"

@export var id := ""


func id_problems() -> PackedStringArray:
	var found := PackedStringArray()
	if RegEx.create_from_string(ID_PATTERN).search(id) == null:
		found.append("id '%s' is not lower case words joined by dots" % id)
	return found
