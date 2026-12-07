class_name LifecycleRelay
extends Node
## The only receiver of the engine's lifecycle notifications. Duplicates and either order
## are reduced to one state. The handler is called first, then the fact is published.

var state: LifecycleState.Value = LifecycleState.Value.FOREGROUND

var _handler: Callable
var _back_handler: Callable
var _events: AppEvents
var _paused := false
var _focused := true


func construct(handler: Callable, back_handler: Callable, events: AppEvents) -> void:
	_handler = handler
	_back_handler = back_handler
	_events = events
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			app_paused()
		NOTIFICATION_APPLICATION_RESUMED:
			app_resumed()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			focus_lost()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			focus_gained()
		NOTIFICATION_OS_MEMORY_WARNING:
			memory_warning()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_requested()


func app_paused() -> void:
	_paused = true
	_update()


## Resuming implies focus, so a missing focus notification cannot leave the game stuck.
func app_resumed() -> void:
	_paused = false
	_focused = true
	_update()


func focus_lost() -> void:
	_focused = false
	_update()


func focus_gained() -> void:
	_focused = true
	_update()


func memory_warning() -> void:
	if _events != null:
		_events.low_memory.publish(MemoryPressure.Value.LOW)


func back_requested() -> void:
	if _back_handler.is_valid():
		_back_handler.call()


func _update() -> void:
	var next := LifecycleState.Value.FOREGROUND
	if _paused:
		next = LifecycleState.Value.BACKGROUND
	elif not _focused:
		next = LifecycleState.Value.INTERRUPTED
	if next == state or _events == null:
		return
	state = next
	_handler.call(next)
	_events.lifecycle_changed.publish(next)
