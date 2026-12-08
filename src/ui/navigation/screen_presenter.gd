@abstract
class_name ScreenPresenter
extends RefCounted
## Decides what one screen shows while it is on the stack. Covering a screen does not end it.

@abstract func back_behaviour() -> BackBehaviour.Value


## Render, then listen. False when the screen cannot be shown.
func enter() -> bool:
	return true


## The screen leaves the stack: stop listening.
func exit() -> void:
	pass


## Used when the behaviour is CUSTOM.
func handle_back() -> void:
	pass
