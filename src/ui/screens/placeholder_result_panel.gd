class_name PlaceholderResultPanel
extends Control
## Temporary result screen, replaced in Phase 17. It owns the RESULT hold while open;
## what Retry and Home mean is decided by boot.

signal retry_pressed
signal home_pressed
signal next_pressed

var _texts: ITextSource
var _pause: IPauseService
var _hold: PauseHold

@onready var title_label: Label = %TitleLabel
@onready var detail_label: Label = %DetailLabel
@onready var retry_button: Button = %RetryButton
@onready var home_button: Button = %HomeButton
@onready var next_button: Button = %NextButton


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	retry_button.pressed.connect(retry_pressed.emit)
	home_button.pressed.connect(home_pressed.emit)
	next_button.pressed.connect(next_pressed.emit)


func bind(texts: ITextSource, pause: IPauseService) -> void:
	_texts = texts
	_pause = pause
	retry_button.text = texts.text_for("result.retry")
	home_button.text = texts.text_for("result.home")
	next_button.text = texts.text_for("result.next")


func show_result(result: RunResult, has_next: bool = false) -> void:
	if _pause == null:
		return
	next_button.visible = has_next
	title_label.text = _texts.text_for("result.won" if result.outcome == RunOutcome.Value.WON else "result.lost")
	detail_label.text = "%s %.1f\n%s %d" % [_texts.text_for("result.seconds"), result.seconds,
		_texts.text_for("hud.hits"), result.hit_count]
	if visible:
		return
	_hold = _pause.acquire(PauseReason.Value.RESULT)
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	_hold.dispose()
	_hold = null
