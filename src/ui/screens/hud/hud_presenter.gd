class_name HudPresenter
extends RefCounted
## Shows one run on the HUD. It reads and listens, and ends with the run.

## Energy at or below this share of the maximum is shown as low.
const LOW_SHARE := 0.25
const COIN: PickupDefinition = preload("res://data/pickups/pickup_coin.tres")

var _view: HudScreen
var _run: RunScope
var _texts: ITextSource
var _open_pause: Callable
var _settings: ISettingsStore
var _profile: IReadOnlyProfile
var _bag := SubscriptionBag.new()
var _coins := 0


func _init(view: HudScreen, run: RunScope, texts: ITextSource, open_pause: Callable,
		settings: ISettingsStore = null, profile: IReadOnlyProfile = null) -> void:
	_view = view
	_run = run
	_texts = texts
	_open_pause = open_pause
	_settings = settings
	_profile = profile


## Current values first, then the changes.
func start() -> void:
	if _settings != null:
		_view.apply_layout(
			bool(_settings.get_value(SettingKeys.controls_swapped())),
			float(_settings.get_value(SettingKeys.controls_scale())))
	_view.reset(_texts.text_for("hud.thrust"), _texts.text_for("hud.pause"),
		_texts.text_for("hud.go"), _texts.text_for("hud.action"))
	if _profile != null and not _profile.has_milestone(Milestones.FTUE_SEEN):
		_view.show_guide(_texts.text_for("hud.guide"))
	_view.set_checkpoints(_run.level.checkpoints.size())
	_view.fill_checkpoints(_run.referee.checkpoint_index + 1)
	_show_energy(_run.energy.value, _run.energy.maximum)
	_show_tries(_run.referee.hit_count)
	_view.countdown_source = _countdown_left
	var has_coins := _run.level.pickups.any(func(p: PickupComponent) -> bool: return p.definition.id == COIN.id)
	_view.show_coins("%s 0" % _texts.text_for("hud.coins") if has_coins else "")
	_bag.add(_run.events.pickup_collected.subscribe(func(info: PickupInfo) -> void:
		var pickup := _run.entity(info.entity_id) as PickupComponent
		if pickup != null and pickup.definition.id == COIN.id:
			_coins += 1
			_view.show_coins("%s %d" % [_texts.text_for("hud.coins"), _coins])))
	_view.pause_pressed.connect(_open_pause)
	_bag.add(_run.events.energy_changed.subscribe(func(change: EnergyChange) -> void:
		_show_energy(change.value, change.maximum)))
	_bag.add(_run.events.hazard_hit.subscribe(func(hit: HazardHitInfo) -> void:
		_view.show_hit()
		_show_tries(hit.hit_count)))
	_bag.add(_run.events.checkpoint_reached.subscribe(func(info: CheckpointInfo) -> void:
		_view.fill_checkpoints(info.index + 1)
		_view.show_toast(_texts.text_for("hud.checkpoint"))))
	_bag.add(_run.events.phase_changed.subscribe(func(change: PhaseChange) -> void:
		if change.to == RunPhase.Value.WON or change.to == RunPhase.Value.LOST:
			_view.set_finished(true)))


func dispose() -> void:
	_bag.dispose()
	if _view.pause_pressed.is_connected(_open_pause):
		_view.pause_pressed.disconnect(_open_pause)
	_view.countdown_source = Callable()


func _countdown_left() -> float:
	if _run.phase == RunPhase.Value.PREPARING or _run.phase == RunPhase.Value.COUNTDOWN:
		return _run.referee.countdown_left_seconds()
	return -1.0


## Out of puff and running low are said in words as well as shown.
func _show_energy(value: float, maximum: float) -> void:
	var empty := not _run.energy.can_thrust()
	var low := empty or value <= maximum * LOW_SHARE
	var key := "hud.energy_empty" if empty else ("hud.energy_low" if low else "hud.energy")
	_view.show_energy(value, maximum, "%s %d" % [_texts.text_for(key), ceili(value - 0.0001)], low)


## Only a level with a limit counts tries.
func _show_tries(hits: int) -> void:
	var limit := _run.referee.attempt_limit()
	_view.show_tries("%s %d" % [_texts.text_for("hud.tries_left"), maxi(limit - hits, 0)] if limit > 0 else "")
