class_name DefaultRemoteConfig
extends IRemoteConfig
## No remote source: the shipped default, held inside its range.


func value_for(key: RemoteKey) -> float:
	return clampf(key.default_value, key.minimum, key.maximum)
