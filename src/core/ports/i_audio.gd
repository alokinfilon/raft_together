@abstract class_name IAudio
extends RefCounted
## Audio playback port for UI/gameplay SFX, thrust loop, and music.


@abstract func play_sfx(cue: String) -> void


@abstract func play_music(cue: String) -> void


@abstract func stop_music() -> void


@abstract func set_thrusting(active: bool) -> void


@abstract func dispose() -> void
