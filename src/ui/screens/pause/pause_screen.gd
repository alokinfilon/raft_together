class_name PauseScreen
extends ScreenView
## The pause menu and the short count before the run goes on.

signal resume_pressed
signal retry_pressed
signal home_pressed
signal countdown_finished

var _left := 0.0

@onready var title_label: Label = %TitleLabel
@onready var buttons: VBoxContainer = %Buttons
@onready var resume_button: Button = %ResumeButton
@onready var retry_button: Button = %RetryButton
@onready var home_button: Button = %HomeButton
@onready var countdown_label: Label = %CountdownLabel


func _ready() -> void:
	resume_button.pressed.connect(resume_pressed.emit)
	retry_button.pressed.connect(retry_pressed.emit)
	home_button.pressed.connect(home_pressed.emit)
	show_buttons()


## Also stops a count in progress.
func show_buttons() -> void:
	_left = 0.0
	set_process(false)
	buttons.visible = true
	title_label.visible = true
	countdown_label.visible = false


## Runs while the game is paused.
func start_countdown(seconds: float) -> void:
	_left = seconds
	buttons.visible = false
	title_label.visible = false
	countdown_label.visible = true
	countdown_label.text = str(ceili(seconds))
	set_process(true)


func is_counting() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		countdown_label.text = str(ceili(_left))
		return
	set_process(false)
	countdown_finished.emit()
