class_name RunRequest
extends RefCounted
## Phase 9 replaces the temporary level, raft and tuning with a level definition.

var level_id: String
## Chosen by boot.
var intent: IIntentSource
var anchor: PlaySceneAnchor
var level_prefab: PackedScene
var raft: RaftDefinition
var tuning: TuningProfile
## Subscribed to run_finished before anything else. May be empty.
var on_finished := Callable()


func _init(level: String, source: IIntentSource) -> void:
	level_id = level
	intent = source
