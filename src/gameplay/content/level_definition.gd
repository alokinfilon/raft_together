class_name LevelDefinition
extends ContentDefinition
## What makes a level: its prefab, and the raft and rules it is played with.

@export var name_key := ""
## Playable without finishing the level before it, for demo and trial courses.
@export var always_open := false
@export var tuning: TuningProfile
@export var raft: RaftDefinition
## Read when boot fills the content provider; a run gets it through a lease.
@export var prefab: PackedScene
## For level choice, from Phase 16. May be missing.
@export var thumbnail: Texture2D
## Music to ask for, from Phase 19. May be empty.
@export var music_cue := ""


func kind() -> String:
	return "level"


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
