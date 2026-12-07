class_name OpStatus
extends RefCounted
## The one result of an operation that can fail or take time.

## FAILED must stay first: a function stopped by a script error returns its type's zero.
enum Value { FAILED, SUCCEEDED, TIMED_OUT, CANCELLED, UNAVAILABLE }
