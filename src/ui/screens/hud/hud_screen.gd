class_name HudScreen
extends Control
## What is on screen during a run: pause button, energy, checkpoints, countdown and the
## touch controls (scheme A: steer on the left, thrust on the right). It only shows and
## reports; HudPresenter decides.

signal pause_pressed

const TOAST_SECONDS := 1.5
const GO_SECONDS := 0.7
const FLASH_SECONDS := 0.4
const GUIDE_SECONDS := 5.0

## Seconds left to count, or a negative number when there is no countdown.
var countdown_source := Callable()

var _go_text := ""
var _digit := -1
var _go_left := 0.0
var _toast_left := 0.0
var _flash_left := 0.0
var _guide_left := 0.0
var _low := false
var _finished := false
var _paused := false
var _pulse := 0.0

@onready var pause_button: Button = %PauseButton
@onready var steer: SteeringControl = %Steer
@onready var thrust: HoldButton = %Thrust
@onready var action: HoldButton = %Action
@onready var action_label: Label = %ActionLabel
@onready var thrust_label: Label = %ThrustLabel
@onready var guide_label: Label = %GuideLabel
@onready var energy_bar: ProgressBar = %EnergyBar
@onready var energy_label: Label = %EnergyLabel
@onready var tries_label: Label = %TriesLabel
@onready var coin_label: Label = %CoinLabel
@onready var pips: HBoxContainer = %Pips
@onready var countdown_label: Label = %CountdownLabel
@onready var toast_label: Label = %ToastLabel
@onready var flash: ColorRect = %Flash
@onready var _top: Control = %Top


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_button.pressed.connect(pause_pressed.emit)
	visible = false


## Shown during a run; the controls answer only while it is being played.
func present(in_run: bool, paused: bool) -> void:
	visible = in_run
	_paused = paused
	_apply()


## Applies control side (left/right) and size scale from settings.
func apply_layout(swapped: bool, control_scale: float) -> void:
	if steer == null or thrust == null:
		return
	var s := clampf(control_scale, 0.75, 1.5)
	_place_corner_control(steer, not swapped, Vector2(400.0, 400.0) * s, 80.0, 40.0)
	_place_corner_control(thrust, swapped, Vector2(300.0, 300.0) * s, 120.0, 90.0)
	if action != null:
		_place_corner_control(action, swapped, Vector2(180.0, 180.0) * s, 120.0 + 300.0 * s + 40.0, 80.0)


func _place_corner_control(control: Control, on_left: bool, scaled_size: Vector2,
		side_margin: float, bottom_margin: float) -> void:
	var edge := 0.0 if on_left else 1.0
	control.anchor_left = edge
	control.anchor_right = edge
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	if on_left:
		control.offset_left = side_margin
		control.offset_right = side_margin + scaled_size.x
	else:
		control.offset_left = -(side_margin + scaled_size.x)
		control.offset_right = -side_margin
	control.offset_top = -(bottom_margin + scaled_size.y)
	control.offset_bottom = -bottom_margin


## Clears what the last run left behind.
func reset(thrust_text: String, pause_text: String, go_text: String, action_text := "") -> void:
	thrust_label.text = thrust_text
	if action_label != null:
		action_label.text = action_text
	pause_button.text = pause_text
	_go_text = go_text
	_digit = -1
	_go_left = 0.0
	_toast_left = 0.0
	_flash_left = 0.0
	_guide_left = 0.0
	countdown_label.visible = false
	toast_label.visible = false
	flash.visible = false
	if guide_label != null:
		guide_label.visible = false
	set_finished(false)


func show_guide(text: String) -> void:
	if guide_label == null or text.is_empty():
		return
	guide_label.text = text
	guide_label.visible = true
	_guide_left = GUIDE_SECONDS


## A won or lost run has nothing left to control or watch.
func set_finished(finished: bool) -> void:
	_finished = finished
	_apply()


func show_energy(value: float, maximum: float, text: String, low: bool) -> void:
	energy_bar.max_value = maximum
	energy_bar.value = value
	energy_label.text = text
	_low = low
	if not low:
		energy_bar.modulate.a = 1.0


func set_checkpoints(count: int) -> void:
	for child in pips.get_children():
		pips.remove_child(child)
		child.queue_free()
	for index in count:
		pips.add_child(CheckpointPip.new())
	pips.visible = count > 0


func fill_checkpoints(passed: int) -> void:
	for index in pips.get_child_count():
		(pips.get_child(index) as CheckpointPip).filled = index < passed


func filled_checkpoints() -> int:
	return pips.get_children().filter(func(p: Node) -> bool: return (p as CheckpointPip).filled).size()


## Empty hides it.
func show_tries(text: String) -> void:
	tries_label.text = text
	tries_label.visible = not text.is_empty()


## Empty hides it.
func show_coins(text: String) -> void:
	coin_label.text = text
	coin_label.visible = not text.is_empty() and not _finished


func show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.visible = true
	_toast_left = TOAST_SECONDS


func show_hit() -> void:
	flash.visible = true
	_flash_left = FLASH_SECONDS


## A button follows only the first finger; pause must work while another holds a control.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null and touch.pressed and not _paused and pause_button.is_visible_in_tree() 			and pause_button.get_global_rect().has_point(touch.position):
		pause_pressed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_count(delta)
	if _toast_left > 0.0:
		_toast_left -= delta
		toast_label.visible = _toast_left > 0.0
	if _flash_left > 0.0:
		_flash_left -= delta
		flash.visible = _flash_left > 0.0
		flash.modulate.a = clampf(_flash_left / FLASH_SECONDS, 0.0, 1.0)
	if _guide_left > 0.0 and guide_label != null:
		_guide_left -= delta
		guide_label.visible = _guide_left > 0.0
	if _low:
		_pulse += delta
		energy_bar.modulate.a = 0.6 + 0.4 * absf(sin(_pulse * 5.0))


## The text changes only when the number does.
func _count(delta: float) -> void:
	var left: float = countdown_source.call() if countdown_source.is_valid() else -1.0
	var digit := ceili(left - 0.0001) if left >= 0.0 else -1
	if digit > 0:
		if digit != _digit:
			countdown_label.text = str(digit)
			countdown_label.visible = true
	elif _digit > 0:
		countdown_label.text = _go_text
		_go_left = GO_SECONDS
	elif countdown_label.visible:
		_go_left -= delta
		countdown_label.visible = _go_left > 0.0
	_digit = digit


func _apply() -> void:
	if steer == null:
		return
	var active := visible and not _paused and not _finished
	steer.set_active(active)
	thrust.set_active(active)
	if action != null:
		action.set_active(active)
		action.visible = not _finished
	steer.visible = not _finished
	thrust.visible = not _finished
	pause_button.visible = not _finished
	_top.visible = not _finished
	coin_label.visible = not _finished and not coin_label.text.is_empty()
