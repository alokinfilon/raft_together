class_name ConsentService
extends IConsentService
## What the player allowed, in consent.dat. A missing, unreadable or older-policy file means
## everything is denied. An empty path keeps the answers in memory only.

## Raise when what is asked changes; earlier answers then no longer count.
const POLICY_VERSION := 1
const SafeWrite := preload("res://src/systems/persistence/safe_write.gd")

var _path: String
var _granted := {}


func _init(path: String = "") -> void:
	_path = path
	_read()


func is_allowed(category: ConsentCategory.Value) -> bool:
	return _granted.get(category, false)


func set_allowed(category: ConsentCategory.Value, allowed: bool) -> void:
	if is_allowed(category) == allowed:
		return
	_granted[category] = allowed
	_write()
	changed.publish(category)


func _read() -> void:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) != OK or not json.data is Dictionary:
		return
	var allowed: Variant = json.data.get("allowed")
	var policy: Variant = json.data.get("policyVersion")
	if not (policy is float and policy == POLICY_VERSION and allowed is Array):
		return
	for name: Variant in allowed:
		if ConsentCategory.Value.has(name):
			_granted[ConsentCategory.Value[name]] = true


func _write() -> void:
	if _path.is_empty():
		return
	var allowed: Array = []
	for name: String in ConsentCategory.Value:
		if is_allowed(ConsentCategory.Value[name]):
			allowed.append(name)
	SafeWrite.replace(_path, JSON.stringify(
		{"policyVersion": POLICY_VERSION, "allowed": allowed}).to_utf8_buffer())
