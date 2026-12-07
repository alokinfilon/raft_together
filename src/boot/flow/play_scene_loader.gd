class_name PlaySceneLoader
extends SceneLoader
## Adds the play scene under the world node and gives its camera the view.

const PLAY := preload("res://scenes/play.tscn")

var _world: Node
var _shell_camera: Camera3D
var _frame: Signal
var _play: Node


func _init(world: Node, shell_camera: Camera3D, frame: Signal) -> void:
	_world = world
	_shell_camera = shell_camera
	_frame = frame


func is_play_loaded() -> bool:
	return is_instance_valid(_play)


func play_root() -> Node:
	return _play if is_play_loaded() else null


func load_play_async() -> OpStatus.Value:
	if is_play_loaded():
		return OpStatus.Value.SUCCEEDED
	_play = PLAY.instantiate()
	_world.add_child(_play)
	var camera := _play.get_node(^"PlayCamera") as Camera3D
	camera.make_current()
	await _frame
	return OpStatus.Value.SUCCEEDED


func unload_play_async() -> OpStatus.Value:
	if is_play_loaded():
		_play.queue_free()
		_play = null
		_shell_camera.make_current()
		await _frame
	return OpStatus.Value.SUCCEEDED
