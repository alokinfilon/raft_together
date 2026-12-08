class_name Subscription
extends RefCounted
## One handler registered on an EventSignal. Dispose it to stop being called.

var _handler: Callable
var _on_dispose: Callable
var _active := true


func _init(handler: Callable, on_dispose: Callable) -> void:
	_handler = handler
	_on_dispose = on_dispose


func is_active() -> bool:
	return _active and _handler.is_valid()


func describe() -> String:
	var owner: Object = _handler.get_object()
	# a lambda that uses nothing of its object reports the script itself
	var script := owner as Script if owner is Script else (owner.get_script() as Script if owner != null else null)
	var where := script.resource_path.get_file() if script != null else "?"
	return "%s %s" % [where, _handler.get_method()]


func invoke(value: Variant) -> void:
	_handler.call(value)


func dispose() -> void:
	if not _active:
		return
	_active = false
	if _on_dispose.is_valid():
		_on_dispose.call()
