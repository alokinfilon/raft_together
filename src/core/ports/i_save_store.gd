@abstract
class_name ISaveStore
extends RefCounted
## The profile's files. Only the repository calls this.

enum File { PRIMARY, BACKUP }

## Removes what an interrupted write left behind.
@abstract func discard_unfinished() -> void

@abstract func read(file: File) -> SaveReadResult

## Replaces the primary file only after verify accepts what was read back, and keeps the
## former one as backup. verify takes PackedByteArray and returns bool.
@abstract func write_atomic(data: PackedByteArray, verify: Callable) -> bool

## Moves a damaged file aside. True when it is no longer in the way.
@abstract func quarantine(file: File) -> bool

@abstract func delete_all() -> bool
