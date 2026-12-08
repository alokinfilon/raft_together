class_name ResultPresenter
extends ScreenPresenter
## Shows a finished run that has already been applied. It grants and saves nothing.


class Shown extends RefCounted:
	var result: RunResult
	var offer_next := false
	## -1 when the level has never been won.
	var best_time_ms := -1
	## False for a profile this version may not write.
	var kept := true


var _view: ResultScreen
var _texts: ITextSource
var _pause: IPauseService
var _commands: AppCommands
var _shown: Shown
var _hold: PauseHold


func _init(view: ResultScreen, texts: ITextSource, pause: IPauseService, commands: AppCommands,
		shown: Shown) -> void:
	_view = view
	_texts = texts
	_pause = pause
	_commands = commands
	_shown = shown


func back_behaviour() -> BackBehaviour.Value:
	return BackBehaviour.Value.CUSTOM


func enter() -> bool:
	if _shown == null:
		return false
	_hold = _pause.acquire(PauseReason.Value.RESULT)
	var result := _shown.result
	var won := result.outcome == RunOutcome.Value.WON
	_view.title_label.text = _texts.text_for("result.won" if won else "result.lost")
	_view.line_label.text = _texts.text_for("result.won_line" if won else "result.lost_line")
	var detail := "%s %.1f\n%s %d" % [_texts.text_for("result.seconds"), result.seconds,
		_texts.text_for("hud.hits"), result.hit_count]
	if _shown.best_time_ms >= 0:
		detail += "\n%s %.1f" % [_texts.text_for("result.best"), _shown.best_time_ms / 1000.0]
	_view.detail_label.text = detail
	_view.saved_label.text = _texts.text_for("result.not_saved")
	_view.saved_label.visible = not _shown.kept
	_view.next_button.text = _texts.text_for("result.next")
	_view.retry_button.text = _texts.text_for("result.retry")
	_view.home_button.text = _texts.text_for("result.home")
	_view.next_button.visible = _shown.offer_next
	_view.next_pressed.connect(_commands.next)
	_view.retry_pressed.connect(_commands.retry)
	_view.home_pressed.connect(_commands.go_home)
	return true


func exit() -> void:
	_view.next_pressed.disconnect(_commands.next)
	_view.retry_pressed.disconnect(_commands.retry)
	_view.home_pressed.disconnect(_commands.go_home)
	_hold.dispose()


func handle_back() -> void:
	_commands.go_home()
