@abstract
class_name IAnalytics
extends RefCounted
## Fire and forget. Must never block or fail the caller.

@abstract func track(event: AnalyticsEvent) -> void
