@abstract
class_name IRemoteConfig
extends RefCounted
## Always answers, inside the key's range, without waiting. A value outside it is ignored.


func value_for(key: RemoteKey) -> float:
	var found := _fetch(key)
	return found if key.allows(found) else key.default_value


## What the source says, unchecked.
@abstract func _fetch(key: RemoteKey) -> float
