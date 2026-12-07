class_name RunId
extends RefCounted
## A random 128-bit value that identifies a result, never a device or a player.
## Whoever composes the run supplies the random bytes.

var _text: String


func _init(bytes: PackedByteArray) -> void:
	_text = bytes.hex_encode()


func equals(other: RunId) -> bool:
	return other != null and other._text == _text


func text() -> String:
	return _text
