class_name AudioDirector
extends Node
## Connects app state, screen navigation, and run events to IAudio cues.

var _audio: IAudio
var _events: AppEvents
var _pause: IPauseService
var _router: ScreenRouter
var _scenes: SceneFlow
var _app_bag := SubscriptionBag.new()
var _run_bag := SubscriptionBag.new()
var _run: RunScope
var _state := AppState.Value.BOOTING


func construct(audio: IAudio, events: AppEvents, pause: IPauseService,
		router: ScreenRouter, scenes: SceneFlow) -> void:
	_audio = audio
	_events = events
	_pause = pause
	_router = router
	_scenes = scenes
	process_mode = Node.PROCESS_MODE_ALWAYS
	_app_bag.add(_events.app_state_changed.subscribe(_on_app_state))
	_app_bag.add(_events.pause_changed.subscribe(_on_pause_changed))
	_app_bag.add(_router.changed.subscribe(_on_screen_changed))


func bind_run(run: RunScope) -> void:
	unbind_run()
	_run = run
	if _run == null:
		return
	_run_bag.add(_run.events.hazard_hit.subscribe(_on_hazard_hit))
	_run_bag.add(_run.events.pickup_collected.subscribe(_on_pickup_collected))
	_run_bag.add(_run.events.checkpoint_reached.subscribe(_on_checkpoint))
	_run_bag.add(_run.events.action_used.subscribe(_on_action_used))
	_run_bag.add(_run.events.phase_changed.subscribe(_on_phase_changed))


func unbind_run() -> void:
	_run_bag.dispose()
	_run = null
	_audio.set_thrusting(false)


func dispose() -> void:
	unbind_run()
	_app_bag.dispose()


func _process(_delta: float) -> void:
	if _run == null or _pause.is_paused() or _run.phase != RunPhase.Value.ACTIVE or _run.motor == null:
		_audio.set_thrusting(false)
		return
	_audio.set_thrusting(_run.motor.granted_thrust)


func _on_app_state(state: AppState.Value) -> void:
	_state = state
	match state:
		AppState.Value.MENU:
			_audio.set_thrusting(false)
			_audio.play_music(AudioCues.MUSIC_MENU)
		AppState.Value.LOADING_LEVEL, AppState.Value.UNLOADING:
			_audio.set_thrusting(false)
		AppState.Value.IN_RUN:
			var cue := AudioCues.MUSIC_RUN
			if _scenes != null and _scenes.catalogue != null and not _scenes.level_id.is_empty():
				var level := _scenes.catalogue.level(_scenes.level_id)
				if level != null and not level.music_cue.is_empty():
					cue = level.music_cue
			_audio.play_music(cue)


func _on_pause_changed(paused: bool) -> void:
	if paused:
		_audio.set_thrusting(false)


func _on_screen_changed(screen_id: int) -> void:
	if _state == AppState.Value.BOOTING or screen_id < 0:
		return
	_audio.play_sfx(AudioCues.UI_CLICK)


func _on_hazard_hit(hit: HazardHitInfo) -> void:
	var cue := AudioCues.HAZARD_BLOCK
	if _run != null:
		var zone := _run.entity(hit.entity_id)
		if zone is HazardComponent and (zone as HazardComponent).definition != null:
			var defined := (zone as HazardComponent).definition.cue
			if not defined.is_empty():
				cue = defined
	_audio.play_sfx(cue)


func _on_pickup_collected(info: PickupInfo) -> void:
	var cue := AudioCues.PICKUP_ENERGY
	if _run != null:
		var zone := _run.entity(info.entity_id)
		if zone is PickupComponent and (zone as PickupComponent).definition != null:
			var defined := (zone as PickupComponent).definition.cue
			if not defined.is_empty():
				cue = defined
	_audio.play_sfx(cue)


func _on_checkpoint(_info: CheckpointInfo) -> void:
	_audio.play_sfx(AudioCues.RUN_CHECKPOINT)


func _on_action_used(_tick: int) -> void:
	_audio.play_sfx(AudioCues.RUN_GO)


func _on_phase_changed(change: PhaseChange) -> void:
	if change.from == RunPhase.Value.COUNTDOWN and change.to == RunPhase.Value.ACTIVE:
		_audio.play_sfx(AudioCues.RUN_GO)
	elif change.to == RunPhase.Value.WON:
		_audio.set_thrusting(false)
		_audio.play_sfx(AudioCues.RUN_WIN)
	elif change.to == RunPhase.Value.LOST:
		_audio.set_thrusting(false)
		_audio.play_sfx(AudioCues.RUN_LOSE)
	elif change.to == RunPhase.Value.LEAVING:
		_audio.set_thrusting(false)
