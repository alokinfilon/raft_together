@abstract
class_name IContentProvider
extends RefCounted
## Hands out content by id. Always await it: a later provider may need time.

## Null when the id is unknown or the request was cancelled.
@abstract func load_async(id: String, cancel: CancelFlag) -> ContentLease
