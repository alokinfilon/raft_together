class_name LevelDefinition
extends ContentDefinition
## What makes a level: its prefab, and the raft and rules it is played with.
## Minimal until Phase 14.

@export var name_key := ""
@export var tuning: TuningProfile
@export var raft: RaftDefinition
## Read when boot fills the content provider; a run gets it through a lease.
@export var prefab: PackedScene


## Empty when the definition is complete. The prefab itself is checked when it is composed.
func problems() -> PackedStringArray:
	var found := id_problems()
	if prefab == null:
		found.append("no prefab")
	if raft == null:
		found.append("no raft")
	else:
		found.append_array(raft.problems())
	if tuning == null:
		found.append("no tuning")
	else:
		found.append_array(tuning.problems())
	return found
