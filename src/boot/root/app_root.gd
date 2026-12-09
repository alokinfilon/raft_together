class_name AppRoot
extends Node
## The composition root: the only place that names concrete classes. It builds, wires and
## starts; decisions live in the flows.

const DEV_SEAM := "res://src/boot/dev_seam/dev_access.gd"

@export var build_config: BuildConfig
@export var world: Node3D
@export var shell_camera: Camera3D
@export var menu: HomeScreen
@export var overlay: LoadingOverlay
@export var error_panel: BootErrorPanel
@export var hud: HudScreen
@export var screens_layer: CanvasLayer
@export var popups_layer: CanvasLayer
@export var notice_scene: PackedScene
@export var confirm_scene: PackedScene
@export var level_select_scene: PackedScene
@export var settings_scene: PackedScene
@export var privacy_scene: PackedScene
@export var pause_scene: PackedScene
@export var result_scene: PackedScene
## The count before a paused run goes on; 0 means none.
@export var resume_countdown_seconds := 1.5
## Between the end of a run and its result screen.
@export var result_delay_seconds := 1.5
@export var catalogue: GameCatalogue

## Development seam. In a release build it changes nothing.
var dev: PortWrappers
var events: AppEvents
var flow: AppFlow
var boot: BootSequence
var crash_reporter: ICrashReporter
var pause: PauseService
var scenes: SceneFlow
## Null until the platform stage has run.
var lifecycle: LifecycleRelay
var policy: PlatformPolicy
## Null until the input stage has run.
var intent: IIntentSource
var profile: ProfileRepository
var settings: ISettingsStore
var audio: IAudio
var router: ScreenRouter
var prompts: ScreenPrompts
## Made at start, so neither is built in the middle of a run.
var pause_view: PauseScreen
var result_view: ResultScreen
## Replaceable until the level list is first opened.
var availability := LevelAvailability.new()

var _scope := AppScope.new()
var _config: BuildConfig
var _clock: IClock
var _log: ILog
var _texts: ITextSource
var _consent: IConsentService
var _analytics: IAnalytics
var _app_mapper: AppAnalyticsMapper
var _crash_candidate: ICrashReporter
var _suspend: SuspendHandler
var _notices: ProfileNotices
var _reset: ResetProgressFlow
var _audio_director: AudioDirector
var _return_to_levels := false
var _shown: ResultPresenter.Shown
var _left_while_loading := false
var _quit := Callable()


func _init() -> void:
	if OS.has_feature("editor") or OS.has_feature("game_dev"):
		dev = (load(DEV_SEAM) as GDScript).new()
	else:
		dev = PortWrappers.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_compose()
	_start_async()


func _exit_tree() -> void:
	_save_now(CommitReason.Value.QUIT)
	_scope.dispose()
	Diagnostics.reset()


func _compose() -> void:
	var replaced: Array[StringName] = []
	_config = (dev.apply(&"build_config", build_config) as BuildConfig).checked(replaced)
	_clock = SystemClock.new()
	_log = dev.apply(&"log", EngineLogSink.new(_config.log_level))
	for property: StringName in replaced:
		_log.write(ILog.Category.BOOT, ILog.Level.WARNING, "Invalid %s in the build config, default used" % property)
	events = AppEvents.new(_log)
	_scope.own(events.dispose)
	pause = PauseService.new(get_tree(), events, _log)
	_scope.own(pause.dispose)
	_texts = dev.apply(&"text_source", EngineTextSource.new(_log))
	_consent = dev.apply(&"consent", ConsentService.new("user://consent.dat"))
	settings = dev.apply(&"settings_store", ConfigSettingsStore.new("user://settings.cfg", events, _log))
	audio = dev.apply(&"audio", AudioPlayerService.new(_log))
	_scope.own(audio.dispose)
	var store: ISaveStore = dev.apply(&"save_store", FileSaveStore.new("user://", _clock))
	profile = ProfileRepository.new(store, JsonProfileSerializer.new(), ProfileMigrator.new(),
		_clock, events, _log)
	_analytics = ConsentGatedAnalytics.new(dev.apply(&"analytics", NullAnalytics.new()), _consent)
	_crash_candidate = dev.apply(&"crash_reporter", NullCrashReporter.new())
	crash_reporter = NullCrashReporter.new()

	var frame := get_tree().process_frame
	var loader: SceneLoader = dev.apply(&"scene_loader", PlaySceneLoader.new(world, shell_camera, frame))
	var composer := RunComposer.new(events, frame, _log)
	var remote: IRemoteConfig = dev.apply(&"remote_config", DefaultRemoteConfig.new())
	var load_deadline := remote.value_for(RemoteKey.level_load_deadline(_config.scene_load))
	scenes = SceneFlow.new(loader, composer, load_deadline, _clock, frame, _scope.cancel, _log)
	_scope.own(scenes.dispose)
	flow = AppFlow.new(scenes, pause, events, _log)
	scenes.on_finished = flow.apply_result
	_app_mapper = AppAnalyticsMapper.new(_analytics, events, _coarse_setting)
	_scope.own(_app_mapper.dispose)
	scenes.analytics = _analytics
	scenes.app_mapper = _app_mapper
	flow.present_result = _present_result
	scenes.on_progress = overlay.set_progress
	_quit = dev.apply(&"quit", get_tree().quit)
	router = ScreenRouter.new({ScreenLayer.Value.SCREENS: screens_layer,
		ScreenLayer.Value.POPUPS: popups_layer}, _log)
	prompts = ScreenPrompts.new(router)
	_notices = ProfileNotices.new(profile, prompts)
	_reset = ResetProgressFlow.new(profile, prompts)
	_scope.own(router.dispose)
	flow.profile = profile
	_suspend = SuspendHandler.new(pause, _can_open_pause_menu, _open_pause, _release_input,
		_save_now.bind(CommitReason.Value.SUSPEND))
	boot = BootSequence.new(_stages(), _clock, frame, _scope.cancel, _log)

	_scope.bag.add(events.app_state_changed.subscribe(_on_app_state))
	_scope.bag.add(events.pause_changed.subscribe(_on_pause_changed))
	_scope.bag.add(events.lifecycle_changed.subscribe(_on_lifecycle))
	_scope.bag.add(events.profile_saved.subscribe(_on_profile_saved))
	_scope.bag.add(events.settings_changed.subscribe(_on_settings_changed))
	error_panel.retry_pressed.connect(_start_async)

	var context := DevContext.new()
	context.events = events
	context.log = _log
	context.pause = pause
	context.scenes = scenes
	context.flow = flow
	context.profile = profile
	context.settings = settings
	context.router = router
	context.host = self
	context.hud = hud
	context.build = _config
	dev.compose_finished(context)


## The order never changes; later phases fill the empty ones.
func _stages() -> Array[BootStage]:
	var short := _config.short_stage
	return [
		BootStage.new("diagnostics", short, _start_diagnostics),
		BootStage.new("platform", short, _start_platform),
		BootStage.new("settings", short, _start_settings),
		BootStage.new("profile", _config.profile_stage, _start_profile, true),
		BootStage.new("audio and catalogue", _config.content_stage, _start_content),  # audio: Phase 19
		BootStage.new("input", short, _start_input),
		BootStage.new("shell UI", _config.shell_stage, _start_shell, true),
		BootStage.new("consent", _config.consent_stage, _nothing),           # nothing asked: no vendor (decision 0029)
		# the adapter has its own deadline, so the stage allows a little more
		BootStage.new("optional services", _config.adapter + 0.5, _start_optional_services),
	]


func _start_async() -> void:
	error_panel.visible = false
	var status: OpStatus.Value = await boot.run_async()
	if status == OpStatus.Value.SUCCEEDED:
		flow.enter_menu()
		_app_mapper.app_ready(int(_clock.since_start() * 1000.0))
	elif not boot.failed_stage.is_empty():
		error_panel.visible = true


## A setting reduced to a small number for counting: on or off. Others count as 0.
func _coarse_setting(key: StringName) -> int:
	for setting: SettingKey in [SettingKeys.audio_mute(), SettingKeys.controls_swapped(), SettingKeys.high_fps()]:
		if setting.name == key:
			return int(bool(settings.get_value(setting)))
	return 0


func _nothing() -> OpStatus.Value:
	return OpStatus.Value.SUCCEEDED


func _start_diagnostics() -> OpStatus.Value:
	Diagnostics.assign(_log)
	_log.write(ILog.Category.BOOT, ILog.Level.INFO, "Version %s (%s, %s)"
		% [_config.version, _config.channel, _config.commit])
	return OpStatus.Value.SUCCEEDED


func _start_platform() -> OpStatus.Value:
	lifecycle = LifecycleRelay.new()
	lifecycle.construct(_suspend.handle, _on_back_requested, events)
	add_child(lifecycle)
	policy = PlatformPolicy.new(events, pause, settings)
	_scope.own(policy.dispose)
	return OpStatus.Value.SUCCEEDED


## Optional: unreadable preferences mean defaults.
func _start_settings() -> OpStatus.Value:
	if not settings.open():
		return OpStatus.Value.FAILED
	pause.set_user_mute(bool(settings.get_value(SettingKeys.audio_mute())))
	if policy != null:
		policy.set_high_fps(bool(settings.get_value(SettingKeys.high_fps())))
	return OpStatus.Value.SUCCEEDED


## Required, but only a file that cannot be read stops it: damaged data is not a failure.
func _start_profile() -> OpStatus.Value:
	for attempt in 3:
		if profile.load_profile() != ProfileStatus.Value.UNAVAILABLE:
			_app_mapper.profile_loaded(profile.status)
			return OpStatus.Value.SUCCEEDED
		await get_tree().process_frame
	return OpStatus.Value.FAILED


## Optional: without it the menus work and starting a run reports a failure.
func _start_content() -> OpStatus.Value:
	if audio is AudioPlayerService:
		(audio as AudioPlayerService).start(self)
	if _audio_director == null:
		_audio_director = AudioDirector.new()
		_audio_director.construct(audio, events, pause, router, scenes)
		add_child(_audio_director)
		_scope.own(_audio_director.dispose)
	var listed: GameCatalogue = dev.apply(&"catalogue", catalogue)
	if listed == null or listed.levels.is_empty():
		return OpStatus.Value.FAILED
	for problem in listed.problems():
		_log.failure(ILog.Category.CONTENT, "catalogue", problem)
	var provider := DirectContentProvider.new(get_tree().process_frame, _log)
	for level in listed.levels:
		if level != null:
			provider.register(level.id, level.prefab)
	scenes.catalogue = listed
	scenes.content = dev.apply(&"content_provider", provider)
	availability.configure(listed, profile)
	return OpStatus.Value.SUCCEEDED


## Optional: without it the menus work and starting a run reports a failure.
func _start_input() -> OpStatus.Value:
	if not TouchIntentSource.is_available():
		return OpStatus.Value.FAILED
	var source := TouchIntentSource.new()
	var listener := InputListener.new()
	listener.construct(source)
	add_child(listener)
	intent = dev.apply(&"intent_source", source)
	scenes.intent = intent
	return OpStatus.Value.SUCCEEDED


func _start_shell() -> OpStatus.Value:
	# reading a text first means a broken text source fails this required stage
	if _texts.text_for("menu.title").is_empty():
		return OpStatus.Value.FAILED
	overlay.bind(_texts)
	_register_screens()
	pause_view = router.prepare(ScreenId.Value.PAUSE) as PauseScreen
	result_view = router.prepare(ScreenId.Value.RESULT) as ResultScreen
	if pause_view == null or result_view == null:
		return OpStatus.Value.FAILED
	return OpStatus.Value.SUCCEEDED


func _register_screens() -> void:
	router.register(ScreenId.Value.HOME, func() -> ScreenView: return menu,
		func(view: ScreenView) -> ScreenPresenter: return HomePresenter.new(view, _texts, router, profile))
	router.register(ScreenId.Value.LEVEL_SELECT,
		func() -> ScreenView: return level_select_scene.instantiate() if level_select_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return LevelSelectPresenter.new(view, _texts,
			scenes.catalogue, profile, availability, flow, router, events, _log))
	router.register(ScreenId.Value.SETTINGS,
		func() -> ScreenView: return settings_scene.instantiate() if settings_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return SettingsPresenter.new(view, _texts,
			settings, router, _reset, events))
	router.register(ScreenId.Value.PRIVACY,
		func() -> ScreenView: return privacy_scene.instantiate() if privacy_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return PrivacyPresenter.new(view, _texts, router))
	router.register(ScreenId.Value.NOTICE,
		func() -> ScreenView: return notice_scene.instantiate() if notice_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return NoticePresenter.new(view, _texts, prompts))
	router.register(ScreenId.Value.CONFIRM,
		func() -> ScreenView: return confirm_scene.instantiate() if confirm_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return ConfirmPresenter.new(view, _texts, prompts))
	router.register(ScreenId.Value.PAUSE,
		func() -> ScreenView: return pause_scene.instantiate() if pause_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return PausePresenter.new(view, _texts, pause, flow,
			prompts, router, resume_countdown_seconds))
	router.register(ScreenId.Value.RESULT,
		func() -> ScreenView: return result_scene.instantiate() if result_scene != null else null,
		func(view: ScreenView) -> ScreenPresenter: return ResultPresenter.new(view, _texts, pause, flow, _shown))
	router.confirm_quit = prompts.confirm.bind("confirm.quit", _save_and_quit)
	router.modal_changed = _on_modal_changed


func _save_and_quit() -> void:
	_save_now(CommitReason.Value.QUIT)
	_quit.call()


## While a popup is up the run's controls let go and stop answering.
func _on_modal_changed(modal: bool) -> void:
	if modal:
		_release_input()
	hud.present(_is_in_run(), modal or pause.is_paused())


func _start_optional_services() -> OpStatus.Value:
	if not _consent.is_allowed(ConsentCategory.Value.CRASH_REPORTING):
		return OpStatus.Value.SUCCEEDED
	var status: OpStatus.Value = await Deadline.met_async(
		_crash_candidate.start_async, _config.adapter, _clock, get_tree().process_frame, _scope.cancel, _log)
	if status == OpStatus.Value.SUCCEEDED:
		crash_reporter = _crash_candidate
	else:
		_log.write(ILog.Category.BOOT, ILog.Level.WARNING, "Crash reporter unavailable for this session")
	return OpStatus.Value.SUCCEEDED


func _release_input() -> void:
	if intent != null:
		intent.reset()


func _on_pause_changed(paused: bool) -> void:
	hud.present(_is_in_run(), paused or prompts.current != null)


## A player who left during a load may come back before it ends: the run waits for them.
func _on_lifecycle(state: LifecycleState.Value) -> void:
	if state != LifecycleState.Value.FOREGROUND 			and flow.state in [AppState.Value.LOADING_LEVEL, AppState.Value.UNLOADING]:
		_left_while_loading = true
	# a count in progress does not carry on for someone who looked away
	if state != LifecycleState.Value.FOREGROUND and router.holds(ScreenId.Value.PAUSE):
		pause_view.show_buttons()


func _on_app_state(state: AppState.Value) -> void:
	hud.present(state == AppState.Value.IN_RUN, pause.is_paused() or prompts.current != null)
	if state == AppState.Value.IN_RUN:
		_show_hud()
	else:
		router.remove(ScreenId.Value.PAUSE)
		router.remove(ScreenId.Value.RESULT)
	match state:
		AppState.Value.MENU:
			_left_while_loading = false
			overlay.hide_cover()
			_show_menu()
		AppState.Value.LOADING_LEVEL, AppState.Value.UNLOADING:
			overlay.show_cover()
			_leave_menu()
		AppState.Value.IN_RUN:
			overlay.hide_cover()
			# a run must not go on behind a popup, or start for a player who looked away
			if prompts.current != null or _left_while_loading:
				_left_while_loading = false
				_open_pause()


## Under any popup already up. A run started from the level list returns to it.
func _show_menu() -> void:
	if _return_to_levels:
		router.push_under(ScreenId.Value.LEVEL_SELECT)
	router.push_under(ScreenId.Value.HOME)
	if not flow.menu_message_key.is_empty():
		prompts.notice(flow.menu_message_key)
	_notices.show_due()


func _leave_menu() -> void:
	if router.holds(ScreenId.Value.HOME):
		_return_to_levels = router.holds(ScreenId.Value.LEVEL_SELECT)
	router.remove(ScreenId.Value.PRIVACY)
	router.remove(ScreenId.Value.SETTINGS)
	router.remove(ScreenId.Value.LEVEL_SELECT)
	router.remove(ScreenId.Value.HOME)


func _on_settings_changed(change: SettingChange) -> void:
	if change.key == SettingKeys.audio_mute().name:
		pause.set_user_mute(bool(settings.get_value(SettingKeys.audio_mute())))


func _on_profile_saved(info: ProfileSavedInfo) -> void:
	# nothing to show it with before the screens are set up, or on the way out
	if not info.success and profile.failed_in_a_row == ProfileRepository.TELL_AFTER:
		prompts.notice("save.failed")


## Synchronous: the process may die as soon as this returns.
func _save_now(reason: CommitReason.Value) -> void:
	if profile == null:
		return
	var started := _clock.since_start()
	profile.commit(reason)
	settings.flush()
	_log.write(ILog.Category.SAVE, ILog.Level.INFO, "%s save handled in %.1f ms"
		% [CommitReason.Value.keys()[reason], (_clock.since_start() - started) * 1000.0])


## One presenter for each run, disposed with it.
func _show_hud() -> void:
	var run := scenes.current_run
	var presenter := HudPresenter.new(hud, run, _texts, _open_pause, settings, profile.current)
	presenter.start()
	run.own(presenter.dispose)
	if _audio_director != null:
		_audio_director.bind_run(run)
		run.own(_audio_director.unbind_run)


## Under any popup already up. Opening it twice does nothing.
func _open_pause() -> void:
	if _can_open_pause_menu():
		router.push_under(ScreenId.Value.PAUSE)


## The result is already applied and written; the screen follows a moment later.
func _present_result(result: RunResult) -> void:
	var shown := ResultPresenter.Shown.new()
	shown.result = result
	var following := scenes.catalogue.next_id(result.level_id)
	shown.offer_next = result.outcome == RunOutcome.Value.WON and not following.is_empty() \
		and availability.is_open(following)
	var record := profile.current.find_level(result.level_id)
	shown.best_time_ms = record.best_time_ms if record != null else -1
	shown.kept = profile.status != ProfileStatus.Value.READ_ONLY
	if result_delay_seconds <= 0.0:
		_show_result(shown)
	else:
		get_tree().create_timer(result_delay_seconds).timeout.connect(_show_result.bind(shown))


## Not if that run is gone by now. Under any popup, such as a failed save.
func _show_result(shown: ResultPresenter.Shown) -> void:
	var run := scenes.current_run
	if not _is_in_run() or run == null or not run.run_id.equals(shown.result.run_id):
		return
	_shown = shown
	router.remove(ScreenId.Value.PAUSE)
	router.push_under(ScreenId.Value.RESULT)


func _is_in_run() -> bool:
	return flow.state == AppState.Value.IN_RUN


## Only a run still being played can be paused; a finished one has its own screen.
func _can_open_pause_menu() -> bool:
	if not _is_in_run() or scenes.current_run == null:
		return false
	return scenes.current_run.phase in [RunPhase.Value.COUNTDOWN, RunPhase.Value.ACTIVE,
		RunPhase.Value.RECOVERING]


## The system back gesture, and Escape on a computer: the top screen decides.
func _on_back_requested() -> void:
	if flow.state == AppState.Value.LOADING_LEVEL:
		flow.cancel_load()
	elif not router.back():
		_open_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_back_requested()
