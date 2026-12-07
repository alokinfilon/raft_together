class_name PortWrappers
extends RefCounted
## What AppRoot asks before using an adapter. This base changes nothing and is all a release
## build has; the development seam in src/boot/dev_seam overrides it.


func apply(_port: StringName, instance: Variant) -> Variant:
	return instance


func compose_finished(_events: AppEvents, _log: ILog) -> void:
	pass
