class_name JsonProfileSerializer
extends IProfileSerializer
## {schemaVersion, savedAtUtc, checksum, payload}, where payload is itself JSON text, so the
## checksum covers exact characters. It detects damage; it is not protection from editing.

## Whole numbers up to here come back from JSON exactly.
const EXACT := 9007199254740992.0


func encode(schema_version: int, saved_at_utc: float, payload: Dictionary) -> PackedByteArray:
	var text := JSON.stringify(payload, "", true, true)
	return JSON.stringify({
		"schemaVersion": schema_version,
		"savedAtUtc": Time.get_datetime_string_from_unix_time(int(saved_at_utc)) + "Z",
		"checksum": _checksum(schema_version, text),
		"payload": text,
	}).to_utf8_buffer()


func try_decode(bytes: PackedByteArray) -> ProfileEnvelope:
	var outer: Variant = _parse(bytes.get_string_from_utf8())
	if not outer is Dictionary:
		return null
	var version: Variant = outer.get("schemaVersion")
	var text: Variant = outer.get("payload")
	if not (version is int and version >= 1 and text is String):
		return null
	var checksum: Variant = outer.get("checksum")
	if not (checksum is String and checksum == _checksum(version, text)):
		return null
	var payload: Variant = _parse(text)
	return ProfileEnvelope.new(version, payload) if payload is Dictionary else null


static func _checksum(version: int, payload: String) -> String:
	return ("%d\n%s" % [version, payload]).sha256_text()


## Null for text that is not JSON. The parser's instance form reports nothing to the log.
static func _parse(text: String) -> Variant:
	var json := JSON.new()
	return _restored(json.data) if json.parse(text) == OK else null


## JSON gives every number back as a float; whole ones become integers again.
static func _restored(value: Variant) -> Variant:
	if value is float and value == floorf(value) and absf(value) <= EXACT:
		return int(value)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _restored(value[key])
	elif value is Array:
		for index: int in value.size():
			value[index] = _restored(value[index])
	return value
