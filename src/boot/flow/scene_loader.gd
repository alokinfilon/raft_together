@abstract
class_name SceneLoader
extends RefCounted
## The engine side of scene flow, so tests can make loading slow or broken.

@abstract func is_play_loaded() -> bool

## The loaded play scene, or null.
@abstract func play_root() -> Node

@abstract func load_play_async() -> OpStatus.Value

@abstract func unload_play_async() -> OpStatus.Value
