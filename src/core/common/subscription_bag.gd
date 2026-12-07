class_name SubscriptionBag
extends RefCounted
## Owned by a scope or screen. Releases everything it holds, newest first.

var _items: Array[RefCounted] = []
var _disposed := false


## item is anything with a dispose() method.
func add(item: RefCounted) -> void:
	if _disposed:
		item.call(&"dispose")
		return
	_items.append(item)


func dispose() -> void:
	if _disposed:
		return
	_disposed = true
	while not _items.is_empty():
		var item: RefCounted = _items.pop_back()
		item.call(&"dispose")
