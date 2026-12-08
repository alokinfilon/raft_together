class_name GameCatalogue
extends Resource
## The levels of the game, in the order they are played, and what they may contain.

@export var levels: Array[LevelDefinition] = []
@export var hazards: Array[HazardDefinition] = []
@export var pickups: Array[PickupDefinition] = []
@export var rafts: Array[RaftDefinition] = []
## Ids that were used once and must not be used again.
@export var reserved_ids := PackedStringArray()


## Null when no level has the id. The first of two equal ids wins.
func level(id: String) -> LevelDefinition:
	for one in levels:
		if one != null and one.id == id:
			return one
	return null


## Empty when there is no level.
func first_id() -> String:
	return levels[0].id if not levels.is_empty() and levels[0] != null else ""


## The level after this one, or empty after the last.
func next_id(id: String) -> String:
	for index in levels.size() - 1:
		if levels[index] != null and levels[index].id == id and levels[index + 1] != null:
			return levels[index + 1].id
	return ""


func problems() -> PackedStringArray:
	var found := PackedStringArray()
	var seen := {}
	for one in levels:
		if one == null:
			found.append("an empty entry")
			continue
		if seen.has(one.id):
			found.append("id '%s' is used twice" % one.id)
		if one.id in reserved_ids:
			found.append("id '%s' is reserved" % one.id)
		seen[one.id] = true
	for definition: ContentDefinition in hazards + pickups:
		if definition == null:
			found.append("an empty entry")
			continue
		if seen.has(definition.id):
			found.append("id '%s' is used twice" % definition.id)
		seen[definition.id] = true
		if definition is HazardDefinition:
			found.append_array((definition as HazardDefinition).problems())
		else:
			found.append_array((definition as PickupDefinition).problems())
	return found
