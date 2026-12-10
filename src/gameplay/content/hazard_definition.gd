class_name HazardDefinition
extends ContentDefinition
## What touching a kind of hazard costs. Read only during a run.

## True when the raft is also put back at its last checkpoint.
@export var out_of_bounds := false
## True when a touch blows the raft up: it vanishes for a moment before it is put back.
@export var blasts := false
## Energy changed by one touch: zero or less.
@export var energy_delta := -10.0
## Sound and effect to ask for, from Phase 19.
@export var cue := ""


func kind() -> String:
	return "hazard"


func problems() -> PackedStringArray:
	var found := id_problems()
	if not is_finite(energy_delta) or energy_delta > 0.0:
		found.append("%s: energy_delta must be zero or less" % id)
	return found
