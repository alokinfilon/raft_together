class_name OpStatus
extends RefCounted
## The one result of an operation that can fail or take time.

enum Value { SUCCEEDED, FAILED, TIMED_OUT, CANCELLED, UNAVAILABLE }
