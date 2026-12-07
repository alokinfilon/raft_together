@abstract
class_name IClock
extends RefCounted
## Wall time, for stamps and deadlines. Rules count ticks instead.

## Seconds since 1970, UTC.
@abstract func utc_now() -> float

## Seconds since the application started.
@abstract func since_start() -> float
