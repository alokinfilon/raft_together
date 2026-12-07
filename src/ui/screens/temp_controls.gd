class_name TempControls
extends Control
## Control scheme A: steer on the left, thrust on the right. Another scheme is another scene
## with these two methods. Temporary, replaced in Phase 17.

@onready var steer: SteeringControl = %Steer
@onready var thrust: HoldButton = %Thrust
@onready var _thrust_label: KeyLabel = %ThrustLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func bind(texts: ITextSource) -> void:
	_thrust_label.bind(texts)


## Shown during a run; usable only while it is not paused.
func present(in_run: bool, paused: bool) -> void:
	visible = in_run
	var active := in_run and not paused
	steer.set_active(active)
	thrust.set_active(active)
