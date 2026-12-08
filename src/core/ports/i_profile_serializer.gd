@abstract
class_name IProfileSerializer
extends RefCounted

@abstract func encode(schema_version: int, saved_at_utc: float, payload: Dictionary) -> PackedByteArray

## Null when the bytes are unreadable or the checksum does not match.
@abstract func try_decode(bytes: PackedByteArray) -> ProfileEnvelope
