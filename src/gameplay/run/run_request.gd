class_name RunRequest
extends RefCounted
## What composing a run needs.

var level: LevelDefinition
## From the level's content lease.
var level_prefab: PackedScene
var anchor: PlaySceneAnchor
## Chosen by boot.
var intent: IIntentSource
## Subscribed to run_finished before anything else. May be empty.
var on_finished := Callable()


func _init(definition: LevelDefinition, source: IIntentSource) -> void:
	level = definition
	intent = source
