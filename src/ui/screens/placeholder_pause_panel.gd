class_name PlaceholderPausePanel
extends Control
## Temporary pause menu, replaced in Phase 17. It owns the USER_MENU hold while open;
## what Retry and Home mean is decided by boot.

signal retry_pressed
signal home_pressed

var _pause: IPauseService
var _hold: PauseHold

@onready var resume_button: Button = %ResumeButton
@onready var retry_button: Button = %RetryButton
@onready var home_button: Button = %HomeButton


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	resume_button.pressed.connect(close)
	retry_button.pressed.connect(retry_pressed.emit)
	home_button.pressed.connect(home_pressed.emit)


func bind(texts: ITextSource, pause: IPauseService) -> void:
	_pause = pause
	resume_button.text = texts.text_for("pause.resume")
	retry_button.text = texts.text_for("pause.retry")
	home_button.text = texts.text_for("pause.home")


func open() -> void:
	if visible or _pause == null:
		return
	_hold = _pause.acquire(PauseReason.Value.USER_MENU)
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	_hold.dispose()
	_hold = null
