class_name SettingsPresenter
extends ScreenPresenter
## Audio mute, control layout, and progress reset.

var _view: SettingsScreen
var _texts: ITextSource
var _settings: ISettingsStore
var _router: ScreenRouter
var _reset: ResetProgressFlow
var _events: AppEvents
var _bag := SubscriptionBag.new()


func _init(view: SettingsScreen, texts: ITextSource, settings: ISettingsStore,
		router: ScreenRouter, reset: ResetProgressFlow, events: AppEvents) -> void:
	_view = view
	_texts = texts
	_settings = settings
	_router = router
	_reset = reset
	_events = events


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.POP


func enter() -> bool:
	_view.title_label.text = _texts.text_for("settings.title")
	_view.back_button.text = _texts.text_for("settings.back")
	_view.mute_check.text = _texts.text_for("settings.mute")
	_view.swap_check.text = _texts.text_for("settings.swap_controls")
	_view.high_fps_check.text = _texts.text_for("settings.high_fps")
	_view.reset_button.text = _texts.text_for("settings.reset")
	_view.read_only_label.text = _texts.text_for("home.read_only")
	_refresh_values()
	_refresh_reset()
	_view.back_pressed.connect(_on_back)
	_view.mute_toggled.connect(_on_mute)
	_view.swap_toggled.connect(_on_swap)
	_view.high_fps_toggled.connect(_on_high_fps)
	_view.scale_changed.connect(_on_scale)
	_view.reset_pressed.connect(_reset.start)
	_bag.add(_events.profile_saved.subscribe(_on_profile_saved))
	return true


func exit() -> void:
	_bag.dispose()
	_view.back_pressed.disconnect(_on_back)
	_view.mute_toggled.disconnect(_on_mute)
	_view.swap_toggled.disconnect(_on_swap)
	_view.high_fps_toggled.disconnect(_on_high_fps)
	_view.scale_changed.disconnect(_on_scale)
	_view.reset_pressed.disconnect(_reset.start)
	_settings.flush()


func _refresh_values() -> void:
	_view.mute_check.set_pressed_no_signal(bool(_settings.get_value(SettingKeys.audio_mute())))
	_view.swap_check.set_pressed_no_signal(bool(_settings.get_value(SettingKeys.controls_swapped())))
	_view.high_fps_check.set_pressed_no_signal(bool(_settings.get_value(SettingKeys.high_fps())))
	var current_scale := float(_settings.get_value(SettingKeys.controls_scale()))
	_view.scale_slider.set_value_no_signal(current_scale)
	_show_scale_label(current_scale)


func _refresh_reset() -> void:
	var offered := _reset.is_offered()
	_view.reset_button.visible = offered
	_view.read_only_label.visible = not offered


func _show_scale_label(value: float) -> void:
	_view.scale_label.text = "%s: %d%%" % [_texts.text_for("settings.control_size"), roundi(value * 100.0)]


func _on_mute(muted: bool) -> void:
	_settings.set_value(SettingKeys.audio_mute(), muted)


func _on_swap(swapped: bool) -> void:
	_settings.set_value(SettingKeys.controls_swapped(), swapped)


func _on_high_fps(enabled: bool) -> void:
	_settings.set_value(SettingKeys.high_fps(), enabled)


func _on_scale(value: float) -> void:
	_settings.set_value(SettingKeys.controls_scale(), value)
	_show_scale_label(value)


func _on_profile_saved(_info: ProfileSavedInfo) -> void:
	if _view.is_inside_tree():
		_refresh_reset()


func _on_back() -> void:
	_router.pop()
