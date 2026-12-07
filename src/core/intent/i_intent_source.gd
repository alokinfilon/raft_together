@abstract
class_name IIntentSource
extends RefCounted
## The only way anything controls the raft: touch, keys, a test, a bot or later a remote player.

## At most once per physics tick.
@abstract func sample(tick: int) -> RaftIntent

## Releases held input: neutral until new input. The action serial never goes back.
@abstract func reset() -> void
