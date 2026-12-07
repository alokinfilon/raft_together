class_name CancelFlag
extends RefCounted
## Cooperative cancellation. The owner sets it; waiting code checks it.

var cancelled := false


func cancel() -> void:
	cancelled = true
