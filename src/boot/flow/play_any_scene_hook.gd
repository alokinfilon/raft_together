extends Node
## Editor only: running play.tscn on its own (F6) starts the game from bootstrap instead.

const BOOTSTRAP := "res://scenes/bootstrap.tscn"


func _ready() -> void:
	if OS.has_feature("editor") and get_tree().current_scene == self:
		get_tree().change_scene_to_file.call_deferred(BOOTSTRAP)
