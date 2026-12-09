class_name HomePresenter
extends ScreenPresenter
## Title, Play, Settings, Privacy, and the marker for a save this version may not write.

var _view: HomeScreen
var _texts: ITextSource
var _router: ScreenRouter
var _profile: ProfileRepository


func _init(view: HomeScreen, texts: ITextSource, router: ScreenRouter, profile: ProfileRepository) -> void:
	_view = view
	_texts = texts
	_router = router
	_profile = profile


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CONFIRM_QUIT


func enter() -> bool:
	_view.title_label.text = _texts.text_for("menu.title")
	_view.play_button.text = _texts.text_for("menu.play")
	_view.settings_button.text = _texts.text_for("settings.title")
	_view.privacy_button.text = _texts.text_for("privacy.title")
	_view.read_only_label.text = _texts.text_for("home.read_only")
	_view.read_only_label.visible = _profile.status == ProfileStatus.Value.READ_ONLY
	_view.play_pressed.connect(_on_play)
	_view.settings_pressed.connect(_on_settings)
	_view.privacy_pressed.connect(_on_privacy)
	return true


func exit() -> void:
	_view.play_pressed.disconnect(_on_play)
	_view.settings_pressed.disconnect(_on_settings)
	_view.privacy_pressed.disconnect(_on_privacy)


func _on_play() -> void:
	_router.push(ScreenId.Value.LEVEL_SELECT)


func _on_settings() -> void:
	_router.push(ScreenId.Value.SETTINGS)


func _on_privacy() -> void:
	_router.push(ScreenId.Value.PRIVACY)
