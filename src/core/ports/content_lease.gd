@abstract
class_name ContentLease
extends RefCounted
## A handle on loaded content. Whoever holds it disposes it; disposing twice does nothing.

## Null once disposed.
@abstract func content() -> Resource

@abstract func dispose() -> void
