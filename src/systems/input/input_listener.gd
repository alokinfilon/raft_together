class_name InputListener
extends Node
## Hands the engine's input events to the touch source.

var _source: TouchIntentSource


func construct(source: TouchIntentSource) -> void:
	_source = source
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	_source.feed(event, not get_tree().paused)
