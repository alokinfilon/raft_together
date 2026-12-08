class_name DefaultRemoteConfig
extends IRemoteConfig
## No remote source and no network: every key has its shipped default.


func _fetch(key: RemoteKey) -> float:
	return key.default_value
