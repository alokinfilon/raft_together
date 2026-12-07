@abstract
class_name ICrashReporter
extends RefCounted
## Optional service. start_async is awaited under a deadline and only when consent allows.

@abstract func start_async() -> OpStatus.Value
