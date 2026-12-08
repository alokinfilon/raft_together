class_name LevelSelectPresenter
extends ScreenPresenter
## Lists the catalogue in its order with what the profile holds about each level.

var _view: LevelSelectScreen
var _texts: ITextSource
## Null when the content could not be read at start.
var _catalogue: GameCatalogue
var _profile: ProfileRepository
var _availability: LevelAvailability
var _commands: AppCommands
var _router: ScreenRouter
var _events: AppEvents
var _log: ILog
var _bag := SubscriptionBag.new()


func _init(view: LevelSelectScreen, texts: ITextSource, catalogue: GameCatalogue,
		profile: ProfileRepository, availability: LevelAvailability, commands: AppCommands,
		router: ScreenRouter, events: AppEvents, log: ILog) -> void:
	_view = view
	_texts = texts
	_catalogue = catalogue
	_profile = profile
	_availability = availability
	_commands = commands
	_router = router
	_events = events
	_log = log


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.POP


func enter() -> bool:
	_view.title_label.text = _texts.text_for("levels.title")
	_view.back_button.text = _texts.text_for("levels.back")
	_view.level_pressed.connect(_commands.play_level)
	_view.back_pressed.connect(_on_back)
	_bag.add(_events.profile_saved.subscribe(_on_saved))
	_render()
	return true


func exit() -> void:
	_view.level_pressed.disconnect(_commands.play_level)
	_view.back_pressed.disconnect(_on_back)
	_bag.dispose()


func _on_back() -> void:
	_router.remove(ScreenId.Value.LEVEL_SELECT)


func _on_saved(_info: ProfileSavedInfo) -> void:
	# the closing save arrives while the screen is being taken down
	if _view.is_inside_tree():
		_render()


func _render() -> void:
	_view.clear()
	if _catalogue == null or _catalogue.levels.is_empty():
		_view.show_message(_texts.text_for("levels.none"))
		return
	for level in _catalogue.levels:
		if level == null:
			continue
		if level.thumbnail == null and not _view.reported_missing.has(level.id):
			_view.reported_missing[level.id] = true
			_log.write(ILog.Category.UI, ILog.Level.WARNING, "%s has no picture" % level.id)
		var record := _profile.current.find_level(level.id)
		var completed := record != null and record.completed
		var open := _availability.is_open(level.id)
		_view.add_tile().show_level(level.id, _texts.text_for(level.name_key), level.thumbnail,
			_status(record, completed, open), completed, open)


func _status(record: LevelRecord, completed: bool, open: bool) -> String:
	if not open:
		return _texts.text_for("levels.locked")
	if not completed:
		return _texts.text_for("levels.not_done")
	if record.best_time_ms < 0:
		return _texts.text_for("levels.done")
	return "%s  %s %.1f %s" % [_texts.text_for("levels.done"), _texts.text_for("levels.best"),
		record.best_time_ms / 1000.0, _texts.text_for("levels.seconds")]
