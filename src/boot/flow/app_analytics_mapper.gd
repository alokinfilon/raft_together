class_name AppAnalyticsMapper
extends RefCounted
## Turns application-level facts into counted events. Lives as long as the app.

## Boot durations in milliseconds; the value sent is the number of limits passed.
const BOOT_BUCKETS_MS := [1000, 2000, 4000]

var _analytics: IAnalytics
var _coarse_value: Callable
var _bag := SubscriptionBag.new()


## coarse_value takes a setting id and returns a small int; without one the value is 0.
func _init(analytics: IAnalytics, events: AppEvents, coarse_value: Callable = Callable()) -> void:
	_analytics = analytics
	_coarse_value = coarse_value
	_bag.add(events.settings_changed.subscribe(_on_setting))


func dispose() -> void:
	_bag.dispose()


func app_ready(boot_ms: int) -> void:
	var bucket := 0
	for limit: int in BOOT_BUCKETS_MS:
		if boot_ms >= limit:
			bucket += 1
	_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.APP_READY, "", bucket, boot_ms))


## Only a profile that needed help is worth counting.
func profile_loaded(status: ProfileStatus.Value) -> void:
	if status in [ProfileStatus.Value.RECOVERED_FROM_BACKUP, ProfileStatus.Value.STARTED_FRESH,
			ProfileStatus.Value.READ_ONLY]:
		_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.SAVE_RECOVERED, "", int(status)))


func load_failed(level_id: String, status: OpStatus.Value) -> void:
	_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.LOAD_FAILED, level_id, int(status)))


func _on_setting(change: SettingChange) -> void:
	var amount := 0
	if _coarse_value.is_valid():
		amount = int(_coarse_value.call(change.key))
	_analytics.track(AnalyticsEvent.new(AnalyticsEvent.Kind.SETTINGS_CHANGED, String(change.key), amount))
