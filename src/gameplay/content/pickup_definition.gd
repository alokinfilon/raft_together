class_name PickupDefinition
extends ContentDefinition
## What a kind of pickup gives. Read only during a run.

## Energy given: more than zero.
@export var energy_delta := 25.0
## Sound and effect to ask for, from Phase 19.
@export var cue := ""


func kind() -> String:
	return "pickup"


func problems() -> PackedStringArray:
	var found := id_problems()
	if not is_finite(energy_delta) or energy_delta <= 0.0:
		found.append("%s: energy_delta must be more than zero" % id)
	return found
