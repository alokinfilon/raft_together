@abstract
class_name IPauseService
extends RefCounted
## Paused while any hold exists. Main thread only; acquiring never fails.

@abstract func acquire(reason: PauseReason.Value) -> PauseHold

@abstract func is_paused() -> bool

## The reasons currently held, one entry per hold.
@abstract func reasons() -> Array[int]
