class_name SuspendHandler
extends RefCounted
## What happens when the app leaves and returns. Synchronous: the process may die at once.
## Phase 5 adds the input reset, Phase 13 the profile commit.

var _pause: IPauseService
var _is_in_run: Callable
var _open_pause_menu: Callable
var _background: PauseHold
var _interrupt: PauseHold


func _init(pause: IPauseService, is_in_run: Callable, open_pause_menu: Callable) -> void:
	_pause = pause
	_is_in_run = is_in_run
	_open_pause_menu = open_pause_menu


func handle(state: LifecycleState.Value) -> void:
	match state:
		LifecycleState.Value.BACKGROUND:
			if _background == null:
				_background = _pause.acquire(PauseReason.Value.APP_BACKGROUND)
		LifecycleState.Value.INTERRUPTED:
			if _interrupt == null:
				_interrupt = _pause.acquire(PauseReason.Value.SYSTEM_INTERRUPT)
		LifecycleState.Value.FOREGROUND:
			# the menu takes its hold before ours go, so no unpaused frame can happen
			if _is_in_run.call():
				_open_pause_menu.call()
			if _background != null:
				_background.dispose()
				_background = null
			if _interrupt != null:
				_interrupt.dispose()
				_interrupt = null
