@abstract
class_name SceneLoader
extends RefCounted
## The engine side of scene flow, so tests can make loading slow or broken.

@abstract func is_play_loaded() -> bool

@abstract func load_play_async() -> OpStatus.Value

@abstract func unload_play_async() -> OpStatus.Value
