extends PortWrappers
## Development seam, left out of release builds. Tools and tests register wrappers before
## AppRoot enters the tree; later registrations are refused.

## The one path from the app into src/dev (decision 0004).
const TOOLS := "res://src/dev/dev_tools_attach.gd"
const Fault := preload("faulting_save_store.gd")

## Published once with a DevContext, after composition and before boot.
var composed := EventSignal.new("dev_composed")

var _wrappers := {}
var _closed := false
var _log: ILog


func _init() -> void:
	var fault := Fault.take_preference()
	if not fault.is_empty():
		self.wrap(&"save_store", func(real: ISaveStore) -> ISaveStore:
			return Fault.new(real, fault, JsonProfileSerializer.new()))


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


func compose_finished(context: DevContext) -> void:
	_closed = true
	_log = context.log
	if ResourceLoader.exists(TOOLS):
		(load(TOOLS) as GDScript).new().attach(context)
	composed.publish(context)
