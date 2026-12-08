class_name EventSignal
extends RefCounted
## A typed fact that zero or more listeners react to. Named EventSignal because
## Signal is a built-in type. Dispatch is synchronous and does not copy the list.

const MAX_DEPTH := 8

## Optional hook for development tools: called with (name, value) before dispatch.
var observer: Callable

var _name: String
var _log: ILog
var _subscriptions: Array[Subscription] = []
var _depth := 0
var _disposed := false
var _needs_compact := false


func _init(signal_name: String = "", log: ILog = null) -> void:
	_name = signal_name
	_log = log


func subscribe(handler: Callable) -> Subscription:
	var subscription := Subscription.new(handler, _on_subscription_disposed)
	if _disposed:
		subscription.dispose()
	else:
		_subscriptions.append(subscription)
	return subscription


func publish(value: Variant) -> void:
	if _disposed:
		return
	if _depth >= MAX_DEPTH:
		if _log != null:
			_log.write(ILog.Category.FLOW, ILog.Level.ERROR,
				"Signal '%s' stopped at depth %d" % [_name, MAX_DEPTH])
		return
	if observer.is_valid():
		observer.call(_name, value)
	_depth += 1
	# handlers added during this publish wait for the next one
	var count := _subscriptions.size()
	for index in count:
		if index >= _subscriptions.size():
			break
		var subscription := _subscriptions[index]
		if subscription.is_active():
			# a script error ends that handler only; the others still run
			subscription.invoke(value)
		else:
			_needs_compact = true
	_depth -= 1
	if _depth == 0 and _needs_compact:
		_compact()


func subscriber_count() -> int:
	var count := 0
	for subscription in _subscriptions:
		if subscription.is_active():
			count += 1
	return count


## The method of each active listener, for finding who did not let go.
func listeners() -> PackedStringArray:
	var found := PackedStringArray()
	for subscription in _subscriptions:
		if subscription.is_active():
			found.append(subscription.describe())
	return found


func dispose() -> void:
	_disposed = true
	_subscriptions.clear()


func _on_subscription_disposed() -> void:
	_needs_compact = true
	if _depth == 0:
		_compact()


func _compact() -> void:
	_needs_compact = false
	var index := _subscriptions.size() - 1
	while index >= 0:
		if not _subscriptions[index].is_active():
			_subscriptions.remove_at(index)
		index -= 1
