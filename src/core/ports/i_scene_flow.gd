@abstract
class_name ISceneFlow
extends RefCounted
## Loads and unloads the play scene. One operation at a time: a second request while busy
## returns UNAVAILABLE. Main thread only. Always await these calls.

@abstract func is_busy() -> bool

@abstract func load_run_async(level_id: String) -> OpStatus.Value

@abstract func reload_run_async() -> OpStatus.Value

@abstract func unload_run_async() -> OpStatus.Value
