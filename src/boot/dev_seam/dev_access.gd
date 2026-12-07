extends PortWrappers
## Development seam, left out of release builds. Tools and tests register wrappers before
## AppRoot enters the tree; later registrations are refused.

## Published once with {events, log}, after composition and before boot.
var composed := EventSignal.new("dev_composed")

var _wrappers := {}
var _closed := false
var _log: ILog


func wrap(port: StringName, wrapper: Callable) -> bool:
	if _closed:
		if _log != null:
			_log.failure(ILog.Category.BOOT, "DevAccess", "wrapper for '%s' registered too late" % port)
		return false
	if not _wrappers.has(port):
		_wrappers[port] = []
	_wrappers[port].append(wrapper)
	return true


func apply(port: StringName, instance: Variant) -> Variant:
	var result: Variant = instance
	for wrapper: Callable in _wrappers.get(port, []):
		result = wrapper.call(result)
	return result


func compose_finished(events: AppEvents, log: ILog) -> void:
	_closed = true
	_log = log
	composed.publish({"events": events, "log": log})
