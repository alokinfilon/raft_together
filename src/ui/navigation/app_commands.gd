@abstract
class_name AppCommands
extends RefCounted
## What a screen may ask of the application. A command that is not allowed now is refused.

@abstract func play_level(level_id: String) -> void

@abstract func retry() -> void

@abstract func next() -> void

@abstract func go_home() -> void
