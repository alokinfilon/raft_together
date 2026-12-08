extends Node
## Editor only: running play.tscn on its own (F6) starts the game from bootstrap instead, and
## the development tools then open a level.

const BOOTSTRAP := "res://scenes/bootstrap.tscn"
## Read by the development tools once the menu is up.
const START_LEVEL := &"editor_start_level"

## The level F6 on this scene opens. Empty means the first in the catalogue.
@export var start_level_id := ""


func _ready() -> void:
	if OS.has_feature("editor") and get_tree().current_scene == self:
		get_tree().root.set_meta(START_LEVEL, start_level_id)
		get_tree().change_scene_to_file.call_deferred(BOOTSTRAP)
