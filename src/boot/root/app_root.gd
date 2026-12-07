class_name AppRoot
extends Node
## The composition root: the only place that names concrete classes. It builds, wires and
## starts; decisions live in the flows.

const DEV_SEAM := "res://src/boot/dev_seam/dev_access.gd"

@export var build_config: BuildConfig
@export var world: Node3D
@export var shell_camera: Camera3D
@export var menu: PlaceholderMenuView
@export var overlay: LoadingOverlay
@export var error_panel: BootErrorPanel

## Development seam. In a release build it changes nothing.
var dev: PortWrappers
var events: AppEvents
var flow: AppFlow
var boot: BootSequence
var crash_reporter: ICrashReporter

var _scope := AppScope.new()
var _config: BuildConfig
var _clock: IClock
var _log: ILog
var _texts: ITextSource
var _consent: IConsentService
var _analytics: IAnalytics
var _crash_candidate: ICrashReporter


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
	_texts = dev.apply(&"text_source", KeyEchoTextSource.new())
	_consent = dev.apply(&"consent", ConsentService.new())
	_analytics = ConsentGatedAnalytics.new(dev.apply(&"analytics", NullAnalytics.new()), _consent)
	_crash_candidate = dev.apply(&"crash_reporter", NullCrashReporter.new())
	crash_reporter = NullCrashReporter.new()

	var frame := get_tree().process_frame
	var loader: SceneLoader = dev.apply(&"scene_loader", PlaySceneLoader.new(world, shell_camera, frame))
	var scenes := SceneFlow.new(loader, _config.scene_load, _clock, frame, _scope.cancel, _log)
	flow = AppFlow.new(scenes, events, _log)
	boot = BootSequence.new(_stages(), _clock, frame, _scope.cancel, _log)

	_scope.bag.add(events.app_state_changed.subscribe(_on_app_state))
	menu.play_pressed.connect(_on_play)
	menu.back_pressed.connect(_on_back)
	error_panel.retry_pressed.connect(_start_async)
	dev.compose_finished(events, _log)


## The order never changes; later phases fill the empty ones.
func _stages() -> Array[BootStage]:
	var short := _config.short_stage
	return [
		BootStage.new("diagnostics", short, _start_diagnostics),
		BootStage.new("platform", short, _nothing),                          # Phase 4
		BootStage.new("settings", short, _nothing),                          # Phase 13
		BootStage.new("profile", _config.profile_stage, _nothing, true),     # Phase 13
		BootStage.new("audio and catalogue", _config.content_stage, _nothing),  # Phases 9, 19
		BootStage.new("input", short, _nothing),                             # Phase 5
		BootStage.new("shell UI", _config.shell_stage, _start_shell, true),
		BootStage.new("consent", _config.consent_stage, _nothing),           # denied until Phase 29
		# the adapter has its own deadline, so the stage allows a little more
		BootStage.new("optional services", _config.adapter + 0.5, _start_optional_services),
	]


func _start_async() -> void:
	error_panel.visible = false
	var status: OpStatus.Value = await boot.run_async()
	if status == OpStatus.Value.SUCCEEDED:
		flow.enter_menu()
		_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.APP_READY))
	elif not boot.failed_stage.is_empty():
		error_panel.visible = true


func _nothing() -> OpStatus.Value:
	return OpStatus.Value.SUCCEEDED


func _start_diagnostics() -> OpStatus.Value:
	Diagnostics.assign(_log)
	_log.write(ILog.Category.BOOT, ILog.Level.INFO, "Version %s (%s, %s)"
		% [_config.version, _config.channel, _config.commit])
	return OpStatus.Value.SUCCEEDED


func _start_shell() -> OpStatus.Value:
	# reading a text first means a broken text source fails this required stage
	if _texts.text_for("menu.title").is_empty():
		return OpStatus.Value.FAILED
	menu.bind(_texts)
	overlay.bind(_texts)
	return OpStatus.Value.SUCCEEDED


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


func _on_app_state(state: AppState.Value) -> void:
	match state:
		AppState.Value.MENU:
			overlay.hide_cover()
			menu.show_menu(flow.menu_message_key)
		AppState.Value.LOADING_LEVEL, AppState.Value.UNLOADING:
			overlay.show_cover()
			menu.show_nothing()
		AppState.Value.IN_RUN:
			overlay.hide_cover()
			menu.show_in_run()


func _on_play() -> void:
	flow.play_level_async("placeholder")


func _on_back() -> void:
	flow.go_home_async()
