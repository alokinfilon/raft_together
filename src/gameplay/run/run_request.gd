class_name RunRequest
extends RefCounted
## Phase 7 adds the rules; Phase 9 replaces the temporary level and raft with a level definition.

var level_id: String
## Chosen by boot.
var intent: IIntentSource
var anchor: PlaySceneAnchor
var level_prefab: PackedScene
var raft: RaftDefinition


func _init(level: String, source: IIntentSource) -> void:
	level_id = level
	intent = source
